# Python テスト戦略規則

## テストライブラリ（固定）

| 役割 | ライブラリ |
|------|-----------|
| テストランナー | pytest |
| 非同期テスト | pytest-asyncio |
| カバレッジ | pytest-cov |
| テストデータファクトリー | factory-boy |
| HTTP クライアント（E2E） | httpx |
| AWS サービスのモック | moto |

## AWS テストの規則

AWS サービス（S3・SQS・DynamoDB・Lambda 等）を使うコードのテストには **moto** を使う。実際の AWS へのリクエストは発生しないため、認証情報不要でローカル・CI で実行できる。

```python
import boto3
import pytest
from moto import mock_aws

@pytest.fixture
def s3_bucket():
    """moto で S3 バケットをセットアップするフィクスチャ"""
    with mock_aws():
        s3 = boto3.client("s3", region_name="ap-northeast-1")
        s3.create_bucket(
            Bucket="test-bucket",
            CreateBucketConfiguration={"LocationConstraint": "ap-northeast-1"},
        )
        yield s3

def test_upload_file_success(s3_bucket) -> None:
    s3_bucket.put_object(Bucket="test-bucket", Key="test.txt", Body=b"hello")
    obj = s3_bucket.get_object(Bucket="test-bucket", Key="test.txt")
    assert obj["Body"].read() == b"hello"
```

**ルール**:
- `@mock_aws` デコレーターまたはコンテキストマネージャーを使う（旧 `@mock_s3` 等の個別デコレーターは非推奨）
- AWS を使う `infrastructure` 層のコードは統合テストで moto を使ってテストする
- 実際の AWS 環境への接続をテストコード内で行うことは禁止
- moto を使うテストは `@pytest.mark.aws` でマークし、必要に応じて分離実行できるようにする

## ディレクトリ構造

```
tests/
├── conftest.py              # 共通フィクスチャ（DBセッション・アプリクライアント等）
├── unit/                    # 単体テスト（domain・application 層）
│   ├── domain/
│   └── application/
├── integration/             # 統合テスト（infrastructure 層：実際の DB を使用）
│   └── infrastructure/
└── e2e/                     # エンドツーエンドテスト（presentation 層）
    └── api/
```

## テスト種別とルール

### 単体テスト（tests/unit/）

- 対象: `domain` / `application` 層
- ポート（リポジトリ等）は `unittest.mock.AsyncMock` でモックする
- DB・外部 API への接続は不要
- 速度: 高速（CI で毎コミット実行）

```python
# tests/unit/application/test_create_user.py
from unittest.mock import AsyncMock
import pytest
from src.application.use_cases.create_user import CreateUserUseCase, CreateUserInput

@pytest.mark.asyncio
async def test_create_user_success() -> None:
    mock_repo = AsyncMock()
    mock_repo.find_by_email.return_value = None

    use_case = CreateUserUseCase(user_repo=mock_repo)
    result = await use_case.execute(CreateUserInput(name="Alice", email="alice@example.com"))

    assert result.user_id is not None
    mock_repo.save.assert_called_once()
```

### 統合テスト（tests/integration/）

- 対象: `infrastructure` 層
- **DB をモックしない**（実際のテスト用 DB を使う）
- テスト用 DB は本番と同じエンジン（PostgreSQL → PostgreSQL）を使う
- テストごとにトランザクションをロールバックし、テスト間の干渉を防ぐ

```python
# tests/integration/infrastructure/test_postgres_user_repository.py
import pytest
from src.infrastructure.repositories.postgres_user_repository import PostgresUserRepository

@pytest.mark.asyncio
@pytest.mark.integration
async def test_find_by_id_returns_none_when_not_found(db_session) -> None:
    repo = PostgresUserRepository(session=db_session)
    result = await repo.find_by_id(user_id=9999)
    assert result is None
```

### E2E テスト（tests/e2e/）

- 対象: `presentation` 層（API エンドポイント全体）
- `httpx.AsyncClient` を使った HTTP レベルのテスト
- 認証フロー・エラーレスポンス・ステータスコードを検証する

```python
# tests/e2e/api/test_user_api.py
import pytest
from httpx import AsyncClient

@pytest.mark.asyncio
async def test_create_user_returns_201(client: AsyncClient) -> None:
    response = await client.post("/users", json={"name": "Alice", "email": "alice@example.com"})
    assert response.status_code == 201
    assert response.json()["user_id"] is not None
```

## 必須フィクスチャ（conftest.py）

```python
# tests/conftest.py
import pytest
from sqlalchemy.ext.asyncio import AsyncSession, create_async_engine
from httpx import AsyncClient, ASGITransport
from src.main import app

TEST_DATABASE_URL = "postgresql+asyncpg://test:test@localhost:5432/test_db"

@pytest.fixture(scope="session")
def engine():
    return create_async_engine(TEST_DATABASE_URL)

@pytest.fixture(scope="function")
async def db_session(engine):
    """各テスト後にロールバックし、DB 状態をクリーンに保つ"""
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
        async with AsyncSession(conn) as session:
            yield session
            await session.rollback()

@pytest.fixture(scope="function")
async def client():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as c:
        yield c
```

## 命名規則

```
test_<対象>_<条件>_<期待結果>

例:
  test_create_user_with_duplicate_email_raises_conflict
  test_find_by_id_when_not_found_returns_none
  test_login_with_invalid_password_returns_401
  test_get_other_user_resource_returns_403
```

## 各ユースケースで必須のテストシナリオ

ハッピーパスに加え、以下を必ず書く（ネガティブテスト必須）:

| シナリオ | 期待するエラー |
|----------|--------------|
| 入力値が不正・空 | バリデーションエラー（422） |
| リソースが存在しない | Not Found（404） |
| 重複・競合 | Conflict（409） |
| 権限がない | Forbidden（403） |
| 未認証 | Unauthorized（401） |

## カバレッジ要件

| レイヤー | 最低カバレッジ |
|---------|--------------|
| domain | 90% 以上 |
| application | 90% 以上 |
| infrastructure | 80% 以上 |
| presentation | E2E テストでカバー |

```bash
# カバレッジ付きで全テストを実行（85% 未満で失敗）
uv run pytest tests/ --cov=src --cov-report=term-missing --cov-fail-under=85
```

## CI 実行コマンド

```bash
# 高速チェック（単体テストのみ）
uv run pytest tests/unit/ -v

# 統合テスト込み
uv run pytest tests/unit/ tests/integration/ -v

# 全テスト＋カバレッジ（PR マージ前）
uv run pytest tests/ --cov=src --cov-report=term-missing --cov-fail-under=85
```

## テストデータ管理

- 各テストは独立して実行できること（実行順に依存しない）
- テストデータの作成は factory-boy を使う（ハードコードしない）
- 統合テストは `db_session` フィクスチャのロールバックで自動クリーンアップする
- E2E テストで作成したデータは teardown で明示的に削除する
