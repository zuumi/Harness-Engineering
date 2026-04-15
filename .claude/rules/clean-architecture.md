# クリーンアーキテクチャ規則

## レイヤー構造

```
src/
├── domain/          # エンティティ・値オブジェクト・ドメインサービス（外部依存ゼロ）
├── application/     # ユースケース・ポート（インターフェース定義）
├── infrastructure/  # DB・外部API・フレームワーク等のアダプター実装
└── presentation/    # HTTPルーター・リクエスト/レスポンス変換
```

## 依存の方向（絶対遵守）

```
presentation → application → domain
infrastructure → application（ポートを実装）
```

逆方向の依存は絶対禁止。`domain` 層は他のどの層にも依存しない。

## 各レイヤーの責務

### domain/
**置くもの**:
- エンティティ（ビジネスロジックを持つオブジェクト）
- 値オブジェクト（不変・同値性で比較）
- ドメインサービス（複数エンティティにまたがるロジック）
- ドメイン例外

**禁止**:
- SQLAlchemy・FastAPI 等の外部ライブラリの import
- DB・HTTPに関する一切の処理

### application/
**置くもの**:
- ユースケースクラス（1クラス1ユースケース原則）
- ポート（リポジトリ・外部サービスの抽象インターフェース）
- アプリケーション例外
- InputModel / OutputModel（DTO）

**禁止**:
- DB の具体的な実装
- HTTPリクエスト/レスポンスオブジェクト

### infrastructure/
**置くもの**:
- リポジトリ実装（SQLAlchemy 等を使用）
- 外部 API クライアントの実装
- DB モデル（ORM 定義）
- DI コンテナ設定・ファクトリー

### presentation/
**置くもの**:
- FastAPI ルーター
- リクエスト/レスポンスの Pydantic モデル
- 認証ミドルウェア
- エラーハンドラー
- DI（FastAPI の `Depends`）の配線

## ポート/アダプターパターン

```python
# application/ports/user_repository.py（ポート：抽象）
from abc import ABC, abstractmethod
from src.domain.user import User

class UserRepository(ABC):
    @abstractmethod
    async def find_by_id(self, user_id: int) -> User | None: ...

    @abstractmethod
    async def save(self, user: User) -> None: ...


# infrastructure/repositories/postgres_user_repository.py（アダプター：実装）
from src.application.ports.user_repository import UserRepository
from src.domain.user import User

class PostgresUserRepository(UserRepository):
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def find_by_id(self, user_id: int) -> User | None:
        # SQLAlchemy を使った実装
        ...
```

## ユースケースの実装パターン

```python
# application/use_cases/create_user.py
from dataclasses import dataclass
from src.application.ports.user_repository import UserRepository
from src.domain.user import User

@dataclass
class CreateUserInput:
    name: str
    email: str

@dataclass
class CreateUserOutput:
    user_id: int

class CreateUserUseCase:
    def __init__(self, user_repo: UserRepository) -> None:
        self._user_repo = user_repo

    async def execute(self, input: CreateUserInput) -> CreateUserOutput:
        user = User.create(name=input.name, email=input.email)
        await self._user_repo.save(user)
        return CreateUserOutput(user_id=user.id)
```

## 依存性の注入

- コンストラクタインジェクションを使う
- `presentation` 層でのみ FastAPI の `Depends` を使い、ユースケースに具体的な実装を注入する
- `application` 層のユースケースはポート（抽象）のみを知る

```python
# presentation/routers/user.py
from fastapi import APIRouter, Depends
from src.infrastructure.di import get_user_repository

router = APIRouter()

@router.post("/users")
async def create_user(
    body: CreateUserRequest,
    user_repo: UserRepository = Depends(get_user_repository),
) -> CreateUserResponse:
    use_case = CreateUserUseCase(user_repo=user_repo)
    output = await use_case.execute(CreateUserInput(name=body.name, email=body.email))
    return CreateUserResponse(user_id=output.user_id)
```

## アーキテクチャ違反のチェック

実装後に以下を確認する:
- `src/domain/` 内のファイルが `sqlalchemy`・`fastapi`・`httpx` 等を import していないこと
- `src/application/` 内のファイルが `sqlalchemy`・`fastapi` を import していないこと
- ユースケースがコンストラクタでポート（ABC）を受け取っていること

```bash
# domain 層の外部依存チェック（出力がゼロであること）
grep -r "import sqlalchemy\|import fastapi\|import httpx" src/domain/ || echo "OK"
grep -r "import sqlalchemy\|import fastapi\|import httpx" src/application/ || echo "OK"
```
