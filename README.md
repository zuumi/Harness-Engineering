# Claude Code 開発パイプライン テンプレート

**spec-planner → tech-architect → arch-reviewer → sprint-generator → app-evaluator** の5エージェント連携パイプラインで、アイデアから動くアプリまで一気通貫で開発できる Claude Code テンプレートです。

---

## 前提条件

| ツール | 用途 |
|--------|------|
| [Claude Code](https://claude.ai/code) CLI | エージェント実行環境 |
| Python 3.11+ | バックエンド開発 |
| [uv](https://docs.astral.sh/uv/) | Python パッケージ管理 |

---

## セットアップ

### 1. テンプレートからリポジトリ作成

GitHub の「**Use this template**」ボタンをクリックして新しいリポジトリを作成します。

### 2. agent-memory パスを更新

`.claude/agents/` 内の各エージェント定義ファイルには、永続メモリのパスがハードコードされています。クローン後に **あなたの環境のパス** へ一括置換してください。

```bash
# 現在のハードコードパスを確認
grep -r "agent-memory" .claude/agents/

# 一括置換（<OLD_PATH> を上記で確認したパス、<YOUR_PATH> を新しいパスに変更）
sed -i 's|<OLD_PATH>|<YOUR_PATH>|g' .claude/agents/*.md
```

### 3. Claude Code を起動してプロジェクトを開始

```
/start-project <プロダクトアイデア（1〜4行）>
```

---

## 5エージェントパイプライン

```
アイデア（1〜4行）
  │
  ▼
┌─────────────┐
│ spec-planner │  仕様書を生成 → specs/<name>-{infrastructure,backend,frontend}.md
└─────────────┘
  │
  ▼
┌────────────────┐
│ tech-architect │  技術スタック・ルールファイル決定 → .claude/rules/
└────────────────┘
  │
  ▼
┌───────────────┐
│ arch-reviewer │  アーキテクチャレビュー → APPROVED / REQUEST_CHANGES
└───────────────┘
  │ APPROVED
  ▼
┌──────────────────┐
│ sprint-generator │  スプリント単位で実装（スプリントごとに繰り返し）
└──────────────────┘
  │
  ▼
┌───────────────┐
│ app-evaluator │  動作検証 → PASS / FAILED
└───────────────┘
```

各エージェントの役割は `CLAUDE.md` に詳述されています。

---

## スラッシュコマンド

| コマンド | 説明 |
|---------|------|
| `/start-project <アイデア>` | 仕様書生成を開始（spec-planner 起動） |
| `/select-stack <プロジェクト名>` | 技術スタック・ルール決定（tech-architect 起動） |
| `/review-stack <プロジェクト名>` | アーキテクチャレビュー（arch-reviewer 起動） |
| `/run-sprint <プロジェクト名> <スプリント番号> <対象>` | スプリント実装（sprint-generator 起動） |

---

## ディレクトリ構造

```
.
├── .claude/
│   ├── agents/                # 5エージェントの定義ファイル
│   │   ├── spec-planner.md
│   │   ├── tech-architect.md
│   │   ├── arch-reviewer.md
│   │   ├── sprint-generator.md
│   │   └── app-evaluator.md
│   ├── agent-memory/          # エージェントの永続メモリ（実行時に自動生成）
│   │   ├── spec-planner/
│   │   ├── tech-architect/
│   │   ├── arch-reviewer/
│   │   ├── sprint-generator/
│   │   └── app-evaluator/
│   ├── commands/              # スラッシュコマンド定義
│   │   ├── start-project.md
│   │   ├── select-stack.md
│   │   ├── review-stack.md
│   │   └── run-sprint.md
│   ├── hooks/                 # 自動実行フック
│   │   ├── auto-format.sh     # Edit/Write 後に ruff format を実行
│   │   ├── block-rm-rf.sh     # rm -rf 系コマンドをブロック
│   │   └── block-env-edit.sh  # .env への書き込みをブロック
│   ├── rules/                 # コーディングルール（tech-architect が生成）
│   │   ├── python-code-style.md
│   │   ├── python-test-strategy.md
│   │   └── clean-architecture.md
│   ├── skills/                # 再利用可能なスキル
│   │   ├── run-ci-checks.md
│   │   └── validate-architecture.md
│   └── settings.json          # Claude Code 設定（権限・フック）
├── specs/                     # 生成された仕様書（spec-planner が出力）
├── src/                       # 実装コード（sprint-generator が出力）
├── tests/                     # テストコード（sprint-generator が出力）
├── CLAUDE.md                  # パイプラインルール・エージェント間ハンドオフ規約
└── README.md
```

---

## 組み込みフック

| フック | タイミング | 効果 |
|--------|-----------|------|
| `auto-format.sh` | Edit / Write 後 | `.py` ファイルを `uv run ruff format` で自動整形 |
| `block-rm-rf.sh` | Bash 実行前 | `rm -rf` 系の危険なコマンドをブロック |
| `block-env-edit.sh` | Edit / Write 前 | `.env` ファイルへの誤書き込みをブロック |
