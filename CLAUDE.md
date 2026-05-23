# プロジェクトルール

## 5エージェント連携パイプライン

このプロジェクトは `spec-planner` → `tech-architect` → `arch-reviewer` → `sprint-generator` → `app-evaluator` の5エージェントで構成される開発パイプラインを持つ。

### エージェント選択の基準

| 状況 | 使うエージェント |
|------|-----------------|
| 何を作るか決まっていない / 仕様書がない | `spec-planner` |
| 仕様書はあるが技術スタック・ルールファイルが未決定 | `tech-architect` |
| ルールファイルはあるが運用・セキュリティレビューが未実施 | `arch-reviewer` |
| レビュー承認済みで実装を進めたい | `sprint-generator` |
| 実装済みの機能を検証したい | `app-evaluator` |

**オーケストレーター（Claude本体）は実装も評価もしない。** 実装は `sprint-generator`、評価は `app-evaluator` に必ず委譲する。

---

## プロジェクトドキュメント構造

### 仕様書（永続的ドキュメント）（`docs/`）

アプリケーション全体の「何を作るか」「どう作るか」を定義する恒久ドキュメント。基本設計が変わらない限り更新しない。`spec-planner` が生成し、`sprint-generator` が進捗更新のみ編集してよい。1ファイル作成ごとに確認・承認を得てから次へ進む。

| ファイル | 生成エージェント | 内容 |
|---------|---------------|------|
| `product-requirements.md` | `spec-planner` | ビジョン・ユーザーストーリー・受け入れ条件・機能/非機能要件 |
| `functional-design.md` | `spec-planner` | アーキテクチャ・ER図・画面遷移図・ワイヤフレーム・API設計 |
| `architecture.md` | `tech-architect` | 技術スタック・開発ツール・技術的制約・パフォーマンス要件 |
| `repository-structure.md` | `tech-architect` | フォルダ構成・ディレクトリの役割・ファイル配置ルール |
| `development-guidelines.md` | `tech-architect` | コーディング規約・命名規則・テスト規約・Git規約 |
| `glossary.md` | `tech-architect` | ドメイン用語定義・英日対応表・コード命名規則 |

### 作業単位のドキュメント（`.steering/[YYYYMMDD]-[開発タイトル]/`）

特定の開発作業における「今回何をするか」を定義するドキュメント。作業ごとに新ディレクトリを作成し、完了後も履歴として保持。スプリントの実装ログも同ディレクトリ内に保存する。

| ファイル | 内容 |
|---------|------|
| `requirements.md` | 変更・追加機能の説明・受け入れ条件・制約事項 |
| `design.md` | 実装アプローチ・変更コンポーネント・影響範囲分析 |
| `tasklist.md` | 実装タスク・進捗・完了条件 |
| `sprint<N>-log.md` | 評価結果・実装内容・カバレッジ・アーキテクチャ決定事項 |

命名規則: `.steering/[YYYYMMDD]-[開発タイトル]/`（例: `.steering/20250115-add-tag-feature/`）

### 図表の記載ルール

- 設計図は関連する `docs/` ファイル内に直接記載（独立フォルダ不要）
- **Mermaid記法を推奨**（Markdownに直接埋め込み可・バージョン管理容易）
- 複雑なワイヤフレーム等は `docs/images/` に PNG/SVG で配置

---

## エージェント間ハンドオフの規約

| ステップ | 渡す情報 | 注意 |
|---------|---------|------|
| spec-planner → tech-architect | `docs/product-requirements.md` + `docs/functional-design.md` | — |
| tech-architect → arch-reviewer | `docs/` 全6ファイル + `.claude/rules/` 全ファイル | — |
| arch-reviewer → sprint-generator (APPROVED) | `docs/` 全6ファイル + `.claude/rules/` 全ファイル + 開始スプリント番号 + 留意事項 | — |
| arch-reviewer → tech-architect (REQUEST_CHANGES) | レポートの「フィードバック」セクション全文 | 最大2回リトライ後エスカレーション |
| sprint-generator → app-evaluator | 実装済みスプリント番号 + テスト実行コマンド（Vitest・Stryker・Playwright）+ アプリURL + 対応する受け入れ基準 + 環境変数設定状況 | 詳細は下記参照 |
| app-evaluator → sprint-generator (FAILED) | レポートの「ジェネレーターへのフィードバック」セクション全文 | 最大3回リトライ後エスカレーション |

---

### sprint-generator → app-evaluator（ハンドオフ必須チェックリスト）

`sprint-generator` は以下をすべて満たしてから `app-evaluator` に渡す。**1項目でも欠けている場合はオーケストレーターがエスカレーションし、`sprint-generator` に対応を依頼する。**

| 項目 | 渡す内容 | 確認基準 |
|------|---------|---------|
| 実装済みスプリント番号 | Sprint N | 番号を明示する |
| Vitest テスト実行コマンド | `pnpm vitest run --coverage` | 全テストがGreen・カバレッジレポート出力済み |
| **Stryker 設定・実行コマンド** | `pnpm stryker run` または等価コマンド | `stryker.config.mjs` が存在すること。未設定なら設定してから渡す |
| **アプリURL（E2E・ブラウザ確認用）** | `http://localhost:3000` または staging URL | 疎通確認済みであること |
| **E2E テスト実行コマンド** | `pnpm playwright test` | `e2e/` 配下に対象スプリントのシナリオが存在すること |
| 対応する受け入れ基準 | `docs/` 内の該当章または箇条書き | スプリント番号に対応していること |
| **環境変数の設定状況** | `.env.example` のどの変数が必要か + 設定済みか | Supabase・Stripe test mode・Anthropic API Key 等の必要変数が設定済みであること |

---

## スプリント進行ルール

1. **1スプリント1評価**: `sprint-generator` が1スプリントを実装したら、必ず `app-evaluator` を呼ぶ
2. **PASS確認後に次スプリントへ**: 評価がPASSするまで次スプリントに進まない
3. **スプリント番号の管理**: `sprint-generator` が仕様書内の進捗マーカーを更新する
4. **全スプリント完了**: 仕様書の全スプリントがPASSしたらパイプライン終了をユーザーに報告

---

## オーケストレーターの禁止事項

- コードを自分で書かない（`sprint-generator` に委譲）
- アプリを自分でテストしない（`app-evaluator` に委譲）
- 評価レポートを受け取らずに次スプリントへ進まない
- `spec-planner` を仕様書（`docs/`）が既存の状態で呼ばない（仕様書の二重生成を防ぐ）
- `tech-architect` をルールファイルが既存の状態で呼ばない（ルールの二重生成を防ぐ）
- `arch-reviewer` の APPROVED なしに `sprint-generator` を呼ばない
- ルールファイル（`.claude/rules/code-style.md` 等）が存在しない状態で `sprint-generator` を呼ばない
- Stryker が未設定・アプリURL が未確認・E2E テストが未整備の状態で `app-evaluator` を呼ばない（`sprint-generator` ハンドオフチェックリストを満たしてから渡す）

---

## エージェントメモリの記録原則（`.claude/agent-memory/`）

エージェントメモリに保存してよい情報は、以下の3条件を**すべて満たすもの**に限る。

### 保存してよい条件

| 条件 | 問い |
|------|------|
| **スプリントをまたいで有効** | 次のスプリントでも同じ判断基準として使えるか？ |
| **行動を変える** | この情報があることで、エージェントの判断・実装が変わるか？ |
| **ファイルから導出不可** | コードや `.steering/` を読めば分かる情報ではないか？ |

### 保存してよい情報の例

- **繰り返しバグパターン**: 過去に複数スプリントで踏んだミス（例: ESLint disable の位置ずれ、INNER JOIN 問題）
- **評価閾値のキャリブレーション**: 「80% 未満は即 FAILED」などパイプライン固有の判定基準
- **プロジェクト全体のアーキテクチャ制約**: 全スプリントに影響する技術的制約（例: Stripe API version、runtime 設定）
- **環境・ディレクトリ情報**: 作業ディレクトリ、既知の環境制限（フックによる書き込みブロックなど）

### 保存してはいけない情報の例

| 保存禁止 | 代わりの保存先 |
|----------|--------------|
| スプリントの実装ファイル一覧 | `.steering/[YYYYMMDD]-[title]/sprint<N>-log.md` |
| テスト件数・カバレッジ数値（スプリント別） | `.steering/[YYYYMMDD]-[title]/sprint<N>-log.md` |
| 受け入れ基準の検証結果（OK/NG ログ） | `.steering/[YYYYMMDD]-[title]/sprint<N>-log.md` |
| PASS/FAILED の評価履歴 | `.steering/[YYYYMMDD]-[title]/sprint<N>-log.md` |
| そのスプリント限りのアーキテクチャ決定 | `.steering/[YYYYMMDD]-[title]/sprint<N>-log.md` |

### エージェント別の責務

| エージェント | メモリに残すもの |
|-------------|----------------|
| `sprint-generator` | 実装ディレクトリ・全スプリント共通の制約・罠になるアーキテクチャ制約 |
| `app-evaluator` | 繰り返しバグパターン・評価閾値・プロジェクト固有の許容事項 |
| `tech-architect` | 技術スタック選定の経緯（仕様書に書けない背景） |
| `arch-reviewer` | レビュー観点・プロジェクト固有のセキュリティ方針 |
| `spec-planner` | プロダクトの意図・スコープ外の決定事項 |

---

## 環境変数・シークレットの取り扱い

### エージェントへの禁止事項

- **全エージェント（spec-planner / tech-architect / arch-reviewer / sprint-generator / app-evaluator）は `.env` を直接 Read してはならない**
- `.env` のパスを推測して読もうとする行為も禁止
- シークレット値をログ・レポート・コードにハードコードしてはならない

### 変数名の把握方法

環境変数の変数名を知る必要がある場合は `.env.example` を参照する:

```
参照先: ./.env.example
```

`.env.example` には変数名のみが記載されており、実際の値は含まれていない。

### エージェントが環境変数を使う場合

- コード内では `process.env.VARIABLE_NAME` / `os.environ["VARIABLE_NAME"]` などで参照する
- 実際の値が必要なテスト・評価を行う場合は、ユーザーに `.env` の設定を依頼し、シェル経由で実行する
- `app-evaluator` がアプリを起動・評価する際も同様（`Bash` でコマンド実行し、OSが `.env` から値を注入する）
