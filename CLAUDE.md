# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
bin/rails server              # Start dev server on localhost:3000
bin/ci                        # Run lint, security audits, and tests (same checks as CI)
bundle exec rspec             # Run all tests
bundle exec rspec spec/models # Run model specs only
bundle exec rspec spec/requests/products_spec.rb # Run single spec file
bundle exec rubocop           # Lint
bundle exec rubocop -A        # Lint with auto-correct
bin/rails db:setup            # Create DB + migrate + seed
bin/rails db:migrate          # Run pending migrations
```

## Architecture

Rails 8.1 monolith with PostgreSQL. Authentication via Devise. UI with Bootstrap 5 (CDN) + Hotwire.

### Domain Model

- **Product** — has many Inventories and StockMovements. Tracks SKU and minimum_quantity for low-stock alerts.
- **Warehouse** — has many Inventories and StockMovements.
- **Inventory** — join between Product and Warehouse with quantity. Composite unique index on [product_id, warehouse_id]. DB check constraint enforces quantity >= 0.
- **StockMovement** — records inbound/outbound operations. quantity must be > 0 (DB check constraint). Enum operation_type: inbound(0), outbound(1).

### Service Layer

**StockMovementService** is the only way to create stock movements. It wraps movement creation + inventory update in a single transaction. Outbound movements fail if inventory would go negative. It locks the inventory row (`SELECT ... FOR UPDATE`) before reading the quantity so concurrent movements are serialized, and creates a missing inventory row with `INSERT ... ON CONFLICT DO NOTHING` so concurrent inbound movements don't hit the unique index.

### Key Patterns

- Controllers use `params.expect()` (Rails 8 strong parameters)
- Status code `:unprocessable_content` (not `:unprocessable_entity` which is deprecated in Rack)
- RuboCop uses `plugins:` syntax (not `require:`)
- User-facing text is Japanese and lives in `config/locales/ja.yml`; use `t` or `human_attribute_name` instead of hardcoding it. Missing attribute names fall back to English without an error
- All controllers require authentication via `before_action :authenticate_user!` in ApplicationController
- There is no sign-up page. Only admins (`users.admin`) can create users, and admins are made only with `bin/rails users:create_admin`, never from a form
- `db/seeds.rb` does nothing in production because the seed accounts use a published password
