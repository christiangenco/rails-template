# Rails Template

A batteries-included Rails 8 starter template. SQLite for everything, passwordless email-code auth, team-based multi-tenancy, Alpine.js, Tailwind CSS v4, Kamal deployment with Litestream backups.

## What's Included

- **Rails 8** with all-SQLite architecture (primary, queue, cache, cable)
- **Passwordless authentication** — emailed 6-digit codes, no passwords
- **Team-based multi-tenancy** — personal team auto-created on signup, all records team-scoped
- **Alpine.js + Turbo** — no Stimulus, no React, no build step
- **Tailwind CSS v4** — dark mode toggle (light/dark/auto), Typography & Forms plugins
- **Rich text editing** — Action Text with Trix editor
- **File uploads** — Active Storage with image variants (libvips)
- **Background jobs** — Solid Queue, Solid Cache, Solid Cable (all SQLite)
- **UI component library** — `btn`, `copy_btn`, `pill`, headings, `time_tag_ago`, TailwindFormBuilder, Pagy pagination
- **Airtable-style filterable columns** — click any table header to sort and filter (text / enum / number / date) via the `Filterable` concern
- **Modal system** — Alpine.js store-driven, replaces Turbo's `confirm()`
- **Landing page** — full marketing homepage with hero, features, testimonials, FAQ
- **Article system** — file-based static articles with YAML front matter, Tailwind Typography, RSS feed
- **Error pages** — styled 404, 422, 500 pages
- **Admin impersonation** — sign in as any user for debugging
- **Deployment** — Kamal 2 + Litestream continuous SQLite backups to S3

---

## Prerequisites

- **Ruby 3.4.1** (see `.ruby-version`)
- **SQLite 3** with development headers (`libsqlite3-dev` on Ubuntu/Debian)
- **libvips** for image processing (`libvips-dev` on Ubuntu/Debian)
- **Docker** (for deployment only)

---

## Getting Started

### 1. Clone and setup

```bash
git clone https://github.com/cgenco/rails-template.git myapp
cd myapp
bin/setup
```

This installs gems and prepares all four SQLite databases.

### 2. Start the dev server

```bash
bin/dev
```

This runs three processes (defined in `Procfile.dev`):
- **web** — Rails server on `http://localhost:3000`
- **css** — Tailwind CSS watcher (recompiles on file changes)
- **jobs** — Solid Queue worker (processes background jobs)

### 3. Sign in

Visit `http://localhost:3000` and enter any email address. In development, emails open in your browser via [letter_opener](https://github.com/ryanb/letter_opener) — no SMTP config needed. The 6-digit code also appears as a yellow autofill button on the code entry page.

### 4. Seed example data (optional)

```bash
bin/rails db:seed
```

Creates an admin user (`admin@example.com`) with 3 example posts.

---

## Configuration

### Rails Credentials

All secrets live in encrypted credentials. Edit with:

```bash
bin/rails credentials:edit
```

The file structure:

```yaml
# Auto-generated — do not change
secret_key_base: <auto>

# Litestream S3 backup credentials (see Deployment section)
litestream:
  access_key_id: YOUR_S3_ACCESS_KEY
  secret_access_key: YOUR_S3_SECRET_KEY

# Production SMTP (uncomment and configure in config/environments/production.rb)
# smtp:
#   user_name: apikey
#   password: SG.xxxx
#   address: smtp.sendgrid.net
#   port: 587
#   domain: myapp.com
```

### Admin Users

Edit `app/models/user.rb` and update the `admin?` method:

```ruby
def admin?
  email.in?(%w[you@example.com])
end
```

Admins can impersonate users via `POST /impersonate/:id`.

### Production Email (SMTP)

Uncomment and configure SMTP in `config/environments/production.rb`:

```ruby
config.action_mailer.smtp_settings = {
  user_name: Rails.application.credentials.dig(:smtp, :user_name),
  password: Rails.application.credentials.dig(:smtp, :password),
  address: "smtp.sendgrid.net",
  port: 587,
  authentication: :plain,
  domain: "myapp.com",
  enable_starttls_auto: true
}
```

Add the credentials:

```bash
bin/rails credentials:edit
```

```yaml
smtp:
  user_name: apikey
  password: SG.your-sendgrid-api-key
  address: smtp.sendgrid.net
  port: 587
  domain: myapp.com
```

### Production Host

Update `config/environments/production.rb`:

```ruby
config.action_mailer.default_url_options = { host: "myapp.com" }
```

### Analytics: pageviews and slow pages

`app/middleware/analytics_middleware.rb` sends one `pageview` event per request with `status`, `duration_ms` and `controller_action` (for example `properties#show`; empty for a path that matches no route). analytics.gxb.vc computes slow pages from these pageviews per route. The app does not send `SlowRequest` exception events and does not collect slow SQL.

To adopt this in an app that still sends `SlowRequest`:

1. Copy `app/middleware/analytics_middleware.rb` from this template. If the app's middleware is customized (for example the sensitive-route handling of another app of ours), keep those parts and make only two changes: add `controller_action: controller_action(env)` to the pageview `track` call, and delete the `SlowRequest` block.
2. In `config/initializers/analytics.rb`, delete the `sql.active_record` subscriber that fills `env["analytics.slow_sql"]`.
3. Delete `SLOW_MS`, `multipart?` and the old SlowRequest tests. Copy `test/middleware/analytics_middleware_test.rb`.
4. Run the suite, commit, deploy. Check with `analytics-cli` that new pageviews have `controller_action` and that no new `SlowRequest` events arrive.

Only the route name, counts and durations are added. No messages, SQL, IDs, IPs or query strings.

---

## Deployment

This app deploys to a single server with [Kamal 2](https://kamal-deploy.org/). Docker images push to GHCR (GitHub Container Registry). SQLite databases live on a Docker volume and are continuously backed up to S3 via [Litestream](https://litestream.io/).

### Quick setup

After cloning the template, run the setup script to configure everything:

```bash
bin/setup-new-project --name myapp --domain myapp.com --server-ip 123.45.67.89
```

This will:
- Regenerate `config/master.key` and credentials with fresh values (nothing is copied from the template's credentials)
- Default the Litestream bucket to `gxb-ls-NAME` (one bucket and one key per app; make them with `~/projects/hq/bin/ls-bucket-per-app provision NAME DIR`)
- Replace all placeholders in `config/deploy.yml` and `config/litestream.yml`
- Print next steps (GitHub secrets, server GHCR login, DNS)

Run `bin/setup-new-project --help` for all options.

### Prerequisites

1. **Server**: Any Linux server with Docker (`curl -fsSL https://get.docker.com | sh`)
2. **GHCR login**: `gh auth login` on the Mac that deploys. `.kamal/secrets` passes `gh auth token` as the registry password (needs `write:packages`). Images go to `ghcr.io/gxbvc/NAME`.
3. **S3 bucket**: One per app, `gxb-ls-NAME`, with its own key (never the shared `genco-backups`)
4. **DNS**: Point your domain to the server IP

### Manual configuration

If you prefer to configure manually instead of using the setup script:

1. Edit `config/deploy.yml` — set service name, server IP, domain, and GHCR image
2. Edit `config/litestream.yml` — set S3 bucket and app-specific path
3. Add credentials: `bin/rails credentials:edit`
   ```yaml
   litestream:
     access_key_id: YOUR_KEY
     secret_access_key: YOUR_SECRET
   ```
4. Log into GHCR on the server:
   ```bash
   ssh root@SERVER "echo 'TOKEN' | docker login ghcr.io -u USERNAME --password-stdin"
   ```

### Deploy

```bash
bin/kamal setup    # First deploy
bin/kamal deploy   # Subsequent deploys
```

### Tailwind v4 + Docker workaround

Tailwind CSS v4's Rust-based filesystem scanner produces incomplete CSS inside Docker's overlayfs. This is handled automatically via three pieces:
1. `.kamal/hooks/pre-build` — builds Tailwind on the host before Docker build
2. `builder.context: .` in `deploy.yml` — preserves pre-built CSS in Docker context
3. `SKIP_TAILWIND_BUILD=1` in `Dockerfile` + `lib/tasks/skip_tailwind.rake` — skips Tailwind during Docker's `assets:precompile`

### Useful Kamal commands

```bash
kamal console              # Rails console on server
kamal logs                 # Tail application logs
kamal shell                # SSH into the container
kamal dbc                  # Database console (SQLite)
kamal app logs             # Application-only logs
kamal accessory logs litestream  # Backup logs
```

### Restoring from backup

If you need to restore from a Litestream backup:

```bash
# Install litestream locally: https://litestream.io/install/

export LITESTREAM_ACCESS_KEY_ID=your_key
export LITESTREAM_SECRET_ACCESS_KEY=your_secret

# Restore each database
litestream restore -o production.sqlite3 \
  s3://my-backups-bucket/myapp/production.sqlite3 \
  -endpoint https://nyc3.digitaloceanspaces.com

# Copy to server
scp production.sqlite3 root@YOUR_SERVER_IP:/var/lib/docker/volumes/myapp_storage/_data/

# Restart
kamal app restart
```

---

## Development

### Adding a new team-scoped resource

```bash
bin/rails generate model Widget name:string team:references created_by:references
```

Edit migration so `created_by` references `users`:

```ruby
t.references :created_by, foreign_key: { to_table: :users }, null: true
```

Model:

```ruby
class Widget < ApplicationRecord
  belongs_to :team
  belongs_to :created_by, class_name: "User", optional: true
  validates :name, presence: true
  scope :newest_first, -> { order(created_at: :desc) }
end
```

Add to `app/models/team.rb`:

```ruby
has_many :widgets, dependent: :destroy
```

Controller:

```ruby
class WidgetsController < ApplicationController
  include TeamScoped
  before_action :set_widget, only: [:show, :edit, :update, :destroy]

  def index
    @pagy, @widgets = pagy(Current.team.widgets.newest_first)
  end

  # ... standard CRUD actions, always scope to Current.team
  private

  def set_widget
    @widget = Current.team.widgets.find(params[:id])
  end
end
```

Routes (inside the team scope in `config/routes.rb`):

```ruby
scope "/teams/:team_id", constraints: { team_id: /\d+/ } do
  resources :widgets
  # ... existing routes
end
```

See `app/controllers/posts_controller.rb` for a complete reference implementation.

### Adding a JavaScript package

```bash
bin/importmap pin <package-name>
```

Then import in `app/javascript/application.js`.

### Airtable-style filterable table columns

Clicking a table header opens a dropdown with sort controls and a type-specific
filter (text search, enum checkboxes, number range, or date range). Filter state
lives entirely in the URL (`?f[col][op]=value&sort=col&dir=desc`), so it survives
reloads, is shareable, and plays nicely with Pagy.

**1. Declare filterable columns on the model** with `include Filterable`:

```ruby
class Product < ApplicationRecord
  include Filterable

  filterable :name,     type: :text,   label: "Name"
  filterable :category, type: :enum,   label: "Category"
  filterable :price,    type: :number, label: "Price"
  filterable :due_on,   type: :date,   label: "Due"
end
```

Operators by type:

| Type     | Operators |
|----------|-----------|
| `text`   | `contains`, `starts_with`, `eq`, `is_empty`, `is_not_empty` |
| `enum`   | `eq`, `neq`, `in`, `not_in` |
| `number` | `eq`, `gte`, `lte`, `between` |
| `date`   | `gte`, `lte`, `is_empty`, `is_not_empty` |

**2. Apply filters/sorting in the controller** with `include FiltersFromParams`:

```ruby
class ProductsController < ApplicationController
  include FiltersFromParams

  def index
    @filterable_model = Product
    scope = apply_url_filters(Product.all)
    scope = apply_url_sorting(scope, { "name" => :name, "price" => :price }, default_sort: "name")
    @pagy, @products = pagy(scope, limit: 50)
  end
end
```

`apply_url_sorting` maps a `sort` key to a column (`Symbol`) or raw SQL
expression (`String`); unparseable date filters and unknown columns are no-ops.

**3. Render the headers + active-filter pills** in the view:

```erb
<table>
  <thead>
    <tr>
      <%= filterable_th "Name", "name", column: "name" %>
      <%= filterable_th "Category", "cat", column: "category" %>
      <%= filterable_th "Price", "price", column: "price", align: :right %>
      <%= sortable_th "Created", "created" %> <%# sort-only, no filter %>
    </tr>
    <%= render "shared/filter_pills", model: Product, clear_path: products_path, colspan: 4 %>
  </thead>
  <tbody>...</tbody>
</table>
```

`filterable_th` reads the column's type (and, for enums, its values) from the
model's `Filterable` declaration. Files: `app/models/concerns/filterable.rb`,
`app/controllers/concerns/filters_from_params.rb`,
`app/javascript/alpine/column_filter.js`, `app/views/shared/_filterable_th.html.erb`,
`app/views/shared/_filter_pills.html.erb`, and the filter helpers in
`app/helpers/ui_helper.rb`.

### Adding an article

Create `app/views/articles/content/my-article.html.erb`:

```erb
---
title: "My Article Title"
description: "A brief description for SEO and article listings."
author: "Your Name"
published_at: 2026-02-15
---

<p>Article content here. Standard HTML, styled by Tailwind Typography.</p>
<h2>Subheading</h2>
<p>More content...</p>
```

It will automatically appear at `/a/my-article` and in the article index at `/a`.

### Mailer previews

Visit `http://localhost:3000/rails/mailers` to preview all email templates.

### Testing error pages

In development:
- `http://localhost:3000/dev/errors/404`
- `http://localhost:3000/dev/errors/500`

---

## Architecture

See [AGENTS.md](./AGENTS.md) for AI-friendly architecture documentation, patterns, and conventions.

| Component | Technology |
|-----------|-----------|
| Database | SQLite (4 databases: primary, queue, cache, cable) |
| Frontend | Alpine.js + Turbo (importmaps, no Node.js) |
| CSS | Tailwind CSS v4 (tailwindcss-rails gem) |
| Auth | Passwordless 6-digit email codes |
| Multi-tenancy | Team-based (every user gets a personal team) |
| Background jobs | Solid Queue |
| Caching | Solid Cache |
| WebSockets | Solid Cable |
| File uploads | Active Storage (local disk) |
| Rich text | Action Text + Trix |
| Pagination | Pagy |
| Icons | Heroicons via rails_icons |
| Deployment | Kamal 2 |
| DB backups | Litestream → S3 |

---

## License

MIT
