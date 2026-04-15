# Python コードスタイル規則

## ツールチェーン（固定）

Sprint 1 で確立し、プロジェクト終了まで変更しない。

| 役割 | ツール | 設定ファイル |
|------|--------|------------|
| パッケージ管理 | **uv** | `pyproject.toml` |
| Linter | **Ruff** | `[tool.ruff]` |
| フォーマッター | **black** | `[tool.black]` |
| 静的型チェック | **mypy** | `[tool.mypy]` |

全設定を `pyproject.toml` に集約する。`setup.cfg` / `.flake8` / `mypy.ini` 等の分散設定ファイルは作らない。

## pyproject.toml 標準設定

```toml
[tool.ruff]
line-length = 88
select = ["E", "F", "I", "UP", "B", "SIM"]
ignore = []

[tool.ruff.per-file-ignores]
"tests/*" = ["S101"]  # assert文を許可

[tool.black]
line-length = 88
target-version = ["py311"]

[tool.mypy]
strict = true
ignore_missing_imports = true
disallow_untyped_defs = true
disallow_any_generics = true
```

## 命名規則

| 対象 | 規則 | 例 |
|------|------|-----|
| クラス | PascalCase | `UserRepository` |
| 関数・メソッド | snake_case | `find_by_id` |
| 定数 | UPPER_SNAKE_CASE | `MAX_RETRY_COUNT` |
| プライベートメンバー | 先頭アンダースコア | `_validate` |
| 型エイリアス・NewType | PascalCase | `UserId = NewType("UserId", int)` |

## 型アノテーション

- すべての関数シグネチャに型アノテーションを付ける（mypy strict 準拠）
- `Any` 型の使用は原則禁止。やむを得ない場合はコメントで理由を記載する
- コレクション型は `list[str]`・`dict[str, int]` 形式（Python 3.9+）を使う
- オプショナルは `str | None` 形式（Python 3.10+）を使う（`Optional[str]` は使わない）

## インポート順序

Ruff の `I` ルールで自動整理される。手動での並び替えは不要。

```python
# 1. 標準ライブラリ
import os
from pathlib import Path

# 2. サードパーティ
from fastapi import FastAPI

# 3. プロジェクト内
from src.domain.user import User
```

## CI チェックコマンド

3コマンドすべてエラーゼロが必須。

```bash
uv run mypy src/
uv run ruff check src/ tests/
uv run black --check src/ tests/
```
