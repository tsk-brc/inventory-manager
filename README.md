# Inventory Manager

Ruby on Rails で構築した倉庫在庫管理システムです。
複数倉庫にまたがる商品の在庫を管理し、入出庫の記録と在庫数の自動更新を行います。

サービス層でのトランザクション管理、DB レベルの整合性制約、RSpec によるテスト整備を意識して実装しています。

## 機能

- **認証** — Devise によるユーザー認証。ログインに10回続けて失敗すると、30分間ログインできなくなる
- **ユーザー管理** — 管理者だけがユーザーの一覧を見て、新しいユーザーを登録できる
- **商品管理** — SKU・最低在庫数つきの CRUD
- **倉庫管理** — 複数倉庫の登録・管理
- **入出庫記録** — 入庫・出庫の記録とトランザクションによる在庫更新
- **ダッシュボード** — 在庫がない商品と低在庫のアラート、倉庫ごとの在庫、直近7日間の入出庫の件数、直近の入出庫履歴
- **在庫一覧** — 倉庫別の在庫状況とステータス表示
- **検索・絞り込み** — 商品・倉庫・在庫・入出庫の各一覧で、キーワードや条件を指定して表示
- **CSVエクスポート** — 商品・在庫・入出庫の各一覧を、絞り込んだ条件のままCSVでダウンロード

## 技術スタック

| 分類 | 技術 |
|------|------|
| 言語 | Ruby 4.0 |
| フレームワーク | Rails 8.1 |
| データベース | PostgreSQL 14+ |
| 認証 | Devise |
| UI | Bootstrap 5, Hotwire (Turbo / Stimulus) |
| ページネーション | Kaminari |
| テスト | RSpec, FactoryBot, Shoulda Matchers |
| 静的解析 | RuboCop (rubocop-rails, rubocop-rspec) |
| セキュリティ | Brakeman, bundler-audit |
| CI | GitHub Actions |

## セットアップ

### 前提条件

- Ruby 4.0.x（[rbenv](https://github.com/rbenv/rbenv) または [asdf](https://asdf-vm.com/) を推奨）
- PostgreSQL 14+（localhost で起動済み）
- Bundler（`gem install bundler`）

### インストール

```bash
git clone https://github.com/tsk-brc/inventory-manager.git
cd inventory-manager
bin/setup
```

`bin/setup` で依存関係のインストール、DB 作成、マイグレーション、seed データの投入まで完了します。

手動で実行する場合:

```bash
bundle install
bin/rails db:setup
```

### サーバー起動

```bash
bin/rails server
```

http://localhost:3000 を開き、seed アカウントでログインできます。

| | |
|---|---|
| Email | `admin@example.com`（管理者） |
| Password | `password` |

ほかに`tokyo-staff@example.com`と`osaka-staff@example.com`でも、同じパスワードでログインできます。この2つは管理者ではありません。

> これらのアカウントは`db/seeds.rb`で作成されるローカル開発用のデータです。商品・倉庫・入出庫履歴のサンプルデータも含まれています。パスワードが公開されているため、本番環境（`RAILS_ENV=production`）では`db:seed`を実行しても何も作りません。

### ユーザーの登録

自分でアカウントを作る画面はありません。管理者がログインし、メニューの「ユーザー」から登録します。

最初の管理者は、サーバーの端末で次のコマンドを実行して作ります。メールアドレスとパスワードは、実行してから入力します。

```bash
bin/rails users:create_admin
```

登録済みのメールアドレスを入力すると、そのユーザーが管理者になります。パスワードは変わりません。管理者の区別がなかったころに作ったDBには管理者がいないので、`bin/rails db:migrate`の後にこのコマンドを実行してください。

### Dockerで起動する

RubyやPostgreSQLを手元に入れなくても、Docker（Docker Compose）があれば起動できます。

```bash
docker compose up
```

初回は、イメージのビルドと、DBの作成・マイグレーション・seedデータの投入まで自動で行います。起動したら http://localhost:6002 を開き、上のseedアカウントでログインできます。

テストやRailsのコマンドは、`web`コンテナで実行します。

```bash
docker compose run --rm web rspec              # 全テスト実行
docker compose run --rm web bin/ci             # CIと同じチェック
docker compose run --rm web bin/rails console  # Railsコンソール
```

- ソースコードはコンテナと共有しているので、編集するとそのまま反映されます。
- Gemfileを変えたときは、`docker compose build`でイメージを作り直してください。
- DBを消して作り直すときは、`docker compose down -v`を実行してから起動し直します。
- Dockerではポート6002を使います。3000・3001はほかのアプリの既定と重なりやすいため使っていません。DBのポートはMacに公開していないので、手元のPostgreSQLともぶつかりません。

## テスト

```bash
bundle exec rspec                              # 全テスト実行
bundle exec rspec spec/models                  # モデルスペック
bundle exec rspec spec/requests                # リクエストスペック
bundle exec rspec spec/services                # サービススペック
bundle exec rspec spec/models/product_spec.rb  # ファイル単位で実行
```

テストを実行すると、SimpleCovが行と分岐のカバレッジを計測し、`coverage/index.html`にレポートを出力します。

```bash
bundle exec simplecov open       # レポートをブラウザで開く
bundle exec simplecov uncovered  # カバレッジの低いファイルを一覧表示
```

CIでは、testジョブの成果物（Artifacts）の`coverage`からレポートをダウンロードできます。行と分岐のカバレッジの数字は、PRのコメントと、CIの実行結果のSummaryにも表示されます。PRのコメントは、pushのたびに最新の数字に書き換わります。

## 静的解析

```bash
bundle exec rubocop       # チェック
bundle exec rubocop -A    # 自動修正
```

## アーキテクチャ

### モデル構成

```
User
 └── has_many :stock_movements

Product
 ├── has_many :inventories
 ├── has_many :warehouses (through :inventories)
 └── has_many :stock_movements

Warehouse
 ├── has_many :inventories
 ├── has_many :products (through :inventories)
 └── has_many :stock_movements

Inventory（商品 × 倉庫）
 ├── belongs_to :product
 └── belongs_to :warehouse
     unique index on [product_id, warehouse_id]

StockMovement
 ├── belongs_to :product
 ├── belongs_to :warehouse
 └── belongs_to :user
     enum operation_type: { inbound, outbound }
```

### 設計上のポイント

**サービス層によるビジネスロジックの分離**

入出庫の記録と在庫数の更新は `StockMovementService` が単一のトランザクション内で処理します。コントローラは在庫を直接操作せず、書き込み経路をサービスに集約することでテストしやすい構成にしています。

**同時に入出庫したときの整合性**

`StockMovementService`は、在庫の行をロック（`SELECT ... FOR UPDATE`）してから在庫数を読みます。同じ商品・倉庫への入出庫が同時に来ても1件ずつ順に処理されるので、在庫数と入出庫の記録が食い違わず、在庫不足のチェックも効きます。

在庫の行がまだない商品・倉庫への入庫では、`INSERT ... ON CONFLICT DO NOTHING`で行を作ってからロックします。同時に入庫が来ても、一意制約違反のエラーになりません。

**DB レベルでのデータ整合性**

バリデーションを通らない書き込み（コンソールやSQLでの直接の更新など）でも不正な値が入らないよう、DBレベルでも制約を設けています。ただし、制約が防ぐのは値そのものが不正な場合だけです。同時の入出庫で在庫数がずれるのは、上のロックで防いでいます。

- `inventories` に `CHECK (quantity >= 0)` を設定 — 在庫数がマイナスになることを防止
- `stock_movements` に `CHECK (quantity > 0)` を設定 — 数量ゼロの入出庫を拒否
- `inventories` に `UNIQUE (product_id, warehouse_id)` を設定 — 商品と倉庫の組み合わせの重複を防止
- 必須カラムに `NOT NULL` と外部キー制約を設定

**テスト構成**

モデル・サービス・リクエストの 3 層で構成しています。

- **モデルスペック** — アソシエーション、バリデーション、スコープ、ビジネスロジック（`Product.low_stock`, `#total_quantity`）
- **サービススペック** — 入庫・出庫による在庫更新、在庫不足時の拒否、不正パラメータの処理、同時に入出庫したときの在庫数（スレッドで同時実行を再現）
- **リクエストスペック** — CRUD の一連のライフサイクル、認証の強制、エラーレスポンス

**CI**

GitHub Actionsで2ジョブを実行しています。lintジョブでRuboCop、Brakeman（静的セキュリティ解析）、bundler-audit（gemの脆弱性チェック）、importmap audit（JavaScriptパッケージの脆弱性チェック）を、testジョブでPostgreSQLのサービスコンテナに対してRSpecを実行します。

手元では`bin/ci`で、同じチェックとテストをまとめて実行できます。

## ライセンス

[MIT](LICENSE)
