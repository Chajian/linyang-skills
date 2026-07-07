#!/usr/bin/env python3
"""SSH command executor using paramiko. Provides a CLI interface for remote command execution and file transfer."""

import argparse
import json
import sys
import os

import paramiko


def create_client(host, user, password=None, key_path=None, port=22, timeout=10):
    client = paramiko.SSHClient()
    client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    connect_kwargs = {
        "hostname": host,
        "port": port,
        "username": user,
        "timeout": timeout,
        "banner_timeout": timeout,
        "auth_timeout": timeout,
    }
    if key_path:
        connect_kwargs["key_filename"] = key_path
    elif password:
        connect_kwargs["password"] = password
        connect_kwargs["look_for_keys"] = False
        connect_kwargs["allow_agent"] = False
    client.connect(**connect_kwargs)
    return client


def exec_command(client, cmd):
    stdin, stdout, stderr = client.exec_command(cmd, timeout=300)
    out = stdout.read().decode("utf-8", errors="replace")
    err = stderr.read().decode("utf-8", errors="replace")
    exit_code = stdout.channel.recv_exit_status()
    return {"stdout": out, "stderr": err, "exit_code": exit_code}


def upload_file(client, local_path, remote_path):
    sftp = client.open_sftp()
    try:
        sftp.put(local_path, remote_path)
        remote_stat = sftp.stat(remote_path)
        return {
            "stdout": f"Uploaded {local_path} -> {remote_path} ({remote_stat.st_size} bytes)",
            "stderr": "",
            "exit_code": 0,
        }
    finally:
        sftp.close()


def download_file(client, remote_path, local_path):
    sftp = client.open_sftp()
    try:
        os.makedirs(os.path.dirname(local_path) or ".", exist_ok=True)
        sftp.get(remote_path, local_path)
        local_size = os.path.getsize(local_path)
        return {
            "stdout": f"Downloaded {remote_path} -> {local_path} ({local_size} bytes)",
            "stderr": "",
            "exit_code": 0,
        }
    finally:
        sftp.close()


def main():
    parser = argparse.ArgumentParser(description="SSH command executor")
    parser.add_argument("--host", required=True)
    parser.add_argument("--user", required=True)
    parser.add_argument("--password", default=None)
    parser.add_argument("--key", default=None, dest="key_path")
    parser.add_argument("--port", type=int, default=22)
    parser.add_argument("--timeout", type=int, default=10)
    parser.add_argument("--cmd", default=None)
    parser.add_argument("--upload", action="store_true")
    parser.add_argument("--download", action="store_true")
    parser.add_argument("--local", default=None)
    parser.add_argument("--remote", default=None)
    args = parser.parse_args()

    try:
        client = create_client(
            host=args.host,
            user=args.user,
            password=args.password,
            key_path=args.key_path,
            port=args.port,
            timeout=args.timeout,
        )
    except Exception as e:
        print(json.dumps({"stdout": "", "stderr": f"Connection failed: {e}", "exit_code": -1}))
        sys.exit(1)

    try:
        if args.upload:
            if not args.local or not args.remote:
                result = {"stdout": "", "stderr": "--upload requires --local and --remote", "exit_code": -1}
            else:
                result = upload_file(client, args.local, args.remote)
        elif args.download:
            if not args.local or not args.remote:
                result = {"stdout": "", "stderr": "--download requires --local and --remote", "exit_code": -1}
            else:
                result = download_file(client, args.remote, args.local)
        elif args.cmd:
            result = exec_command(client, args.cmd)
        else:
            result = {"stdout": "", "stderr": "No action specified. Use --cmd, --upload, or --download.", "exit_code": -1}

        print(json.dumps(result))
    except Exception as e:
        print(json.dumps({"stdout": "", "stderr": str(e), "exit_code": -1}))
        sys.exit(1)
    finally:
        client.close()


if __name__ == "__main__":
    main()
