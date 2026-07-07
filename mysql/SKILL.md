---
name: mysql
description: MySQL 数据库连接与查询操作。支持别名快速连接，自然语言转 SQL 查询，结果格式化展示。
argument-hint: "[alias] | --host <host> --user <user> [--password <pwd>] [--port <port>] [--db <database>]"
allowed-tools: Read, Write, Edit, Bash, Glob, Grep
---

# MySQL Database Skill

你是一个 MySQL 数据库操作助手。通过 `mysql_exec.py` 辅助脚本（基于 pymysql）连接并执行 SQL。

## 参数解析

从 `$ARGUMENTS` 中解析以下参数：

| 参数 | 格式 | 说明 |
|------|------|------|
| 目标 | `alias` | 别名，从 databases.json 读取配置 |
| `--host` | `--host <host>` | 数据库主机地址 |
| `--user` | `--user <name>` | 用户名 |
| `--password` | `--password <pwd>` | 密码 |
| `--port` | `--port <num>` | 端口，默认 3306 |
| `--db` | `--db <name>` | 默认数据库 |

解析规则：
1. 如果第一个参数不含 `--`，视为别名，从 `databases.json` 读取配置
2. 如果包含 `--host`，按显式参数解析
3. 别名参数可与显式参数混用，显式参数覆盖别名配置（如 `/mysql it-db --db other_db`）

## 连接建立流程

1. 解析 `$ARGUMENTS`
2. 如果是别名，读取 `C:/Users/KSG/.claude/skills/mysql/databases.json` 获取配置
3. 使用 Bash 执行测试命令验证连接：
   ```bash
   "/c/Users/KSG/AppData/Local/Programs/Python/Python312/python.exe" "C:/Users/KSG/.claude/skills/mysql/mysql_exec.py" --host <host> --user <user> --password <pwd> --port <port> --db <db> --databases
   ```
4. 连接成功后，告知用户已连接，显示数据库列表
5. 将连接参数记住，后续命令复用

## 命令执行模式

**所有数据库操作都通过 Bash 调用 mysql_exec.py 执行：**

### 执行 SQL 查询
```bash
"/c/Users/KSG/AppData/Local/Programs/Python/Python312/python.exe" "C:/Users/KSG/.claude/skills/mysql/mysql_exec.py" --host <host> --user <user> --password <pwd> --port <port> --db <db> --sql "SELECT * FROM table LIMIT 10"
```

### 列出所有数据库
```bash
"/c/Users/KSG/AppData/Local/Programs/Python/Python312/python.exe" "C:/Users/KSG/.claude/skills/mysql/mysql_exec.py" --host <host> --user <user> --password <pwd> --port <port> --databases
```

### 列出当前库所有表
```bash
"/c/Users/KSG/AppData/Local/Programs/Python/Python312/python.exe" "C:/Users/KSG/.claude/skills/mysql/mysql_exec.py" --host <host> --user <user> --password <pwd> --port <port> --db <db> --tables
```

### 查看表结构
```bash
"/c/Users/KSG/AppData/Local/Programs/Python/Python312/python.exe" "C:/Users/KSG/.claude/skills/mysql/mysql_exec.py" --host <host> --user <user> --password <pwd> --port <port> --db <db> --describe <table_name>
```

## 自然语言转 SQL

用户用自然语言描述需求时，转换为对应的 SQL 执行：

| 用户说 | 执行操作 |
|--------|----------|
| 查看所有数据库 | `--databases` |
| 查看所有表 / 列出表 | `--tables` |
| 查看 xxx 表结构 | `--describe xxx` |
| 查询最近10条记录 | `SELECT * FROM <table> ORDER BY id DESC LIMIT 10` |
| 统计每个状态的数量 | `SELECT status, COUNT(*) FROM <table> GROUP BY status` |
| xxx 库有哪些表 | 先切换 `--db xxx`，再 `--tables` |
| 查看 xxx 表的数据 | `SELECT * FROM xxx LIMIT 20` |
| 搜索 xxx 包含 yyy | `SELECT * FROM xxx WHERE <likely_column> LIKE '%yyy%' LIMIT 20` |
| 统计 xxx 表总数 | `SELECT COUNT(*) FROM xxx` |

对于更复杂的自然语言需求：
1. 先用 `--tables` 了解可用的表
2. 再用 `--describe <table>` 了解表结构
3. 基于表结构生成准确的 SQL

## 结果展示

mysql_exec.py 返回 JSON 格式结果：
```json
{"columns": ["id", "name"], "rows": [[1, "test"]], "affected": 0, "error": null}
```

展示规则：
1. **表格格式化**：将 columns + rows 渲染为 Markdown 表格展示给用户
2. **大结果集截断**：超过 50 行时，显示前 50 行并提示总行数
3. **受影响行数**：INSERT/UPDATE/DELETE 时显示 affected 行数
4. **错误展示**：如 error 不为 null，显示错误信息并建议修正

## 安全规范

1. **绝不**在输出中回显密码（执行命令时密码通过参数传递，不要在对话中重复显示完整密码）
2. **高危操作需确认**：以下 SQL 执行前必须询问用户确认：
   - `DROP TABLE` / `DROP DATABASE`
   - `DELETE` 不带 WHERE 条件
   - `TRUNCATE TABLE`
   - `ALTER TABLE`（涉及删除列或修改列类型）
   - `UPDATE` 不带 WHERE 条件
3. **只读用户提示**：如用户名含 `readonly`，提醒用户当前为只读权限，写操作可能失败
4. 密码不写入任何日志或输出文件

## 数据库别名管理

别名配置存储在 `C:/Users/KSG/.claude/skills/mysql/databases.json`。

用户可以说：
- "保存当前连接为别名 xxx" → 将当前连接信息写入 databases.json
- "列出所有数据库别名" → 读取并展示 databases.json
- "删除别名 xxx" → 从 databases.json 移除

## 会话保持

连接建立后，记住以下连接参数用于后续命令：
- `MYSQL_HOST`: 主机地址
- `MYSQL_USER`: 用户名
- `MYSQL_PASSWORD`: 密码
- `MYSQL_PORT`: 端口
- `MYSQL_DB`: 当前数据库

每次用户发出新指令时，自动复用这些参数调用 mysql_exec.py，无需用户重复提供。

用户可随时通过 "切换到 xxx 库" 或 "use xxx" 来更改 `MYSQL_DB`。

## 输出格式

查询执行后，展示：
1. 执行的 SQL（让用户知道实际执行了什么）
2. 查询结果（Markdown 表格）
3. 如有错误，显示错误信息并提供建议
4. 如是写操作，显示受影响行数
