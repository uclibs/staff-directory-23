# Staff Directory

UC Libraries staff directory application. Manages employees and departments with Devise-based authentication.

**Stack:** Rails 8.1.4.1, Ruby 4.0.10, MySQL (development/production), SQLite (test). JavaScript via Shakapacker 10.3 (webpack 5 + Babel); styles via Sprockets and Sass.

---

## Requirements

- **Homebrew** (macOS)
- **Ruby 4.0.10** (e.g. [rbenv](https://github.com/rbenv/rbenv))
- **Rails 8.1.4.1** (installed via Bundler)
- **MySQL** (Homebrew on macOS)
- **zstd** (compression library, for mysql2 native extension)
- **Node.js** (version in [.nvmrc](.nvmrc), managed via [nvm](https://github.com/nvm-sh/nvm))
- **Corepack-enabled Yarn 4.0.x** (for JavaScript dependencies; project is pinned via `packageManager`)

---

## Setup (macOS, Apple Silicon)

This project uses MySQL via the mysql2 gem. On macOS (especially Apple Silicon), extra steps may be needed so native extensions build correctly.

### 1. Install system dependencies

```bash
brew install mysql zstd
```

### 2. Ruby

```bash
rbenv install 4.0.10   # if not already installed
rbenv local 4.0.10
gem install bundler
```

A deploy installs this version on the server when it is missing from `~/.rbenv/versions`. If `~/.rbenv/plugins/ruby-build` is a git checkout, the deploy updates it first so the version definition exists.

Configure Bundler to build mysql2 correctly:

```bash
bundle config build.mysql2 --with-mysql-config=/opt/homebrew/opt/mysql/bin/mysql_config
```

### 3. Node.js

```bash
nvm install
nvm use
npm install -g corepack   # Node 25+ does not ship Corepack
corepack enable
yarn install
```

### 4. Gems and database

```bash
bundle install
cp config/database.yml.example config/database.yml   # if needed; edit with your DB settings
bundle exec rails db:create
bundle exec rails db:migrate
bundle exec rails db:seed
```

### 5. Create a user (optional)

**Option A — Rake task (run in terminal, not in Rails console):**

```bash
EMAIL=yourname@uc.edu PASSWORD=securepassword bundle exec rails users:create
```
Replace the email and password with the user’s real credentials.

**Option B — Rails console:**

```bash
bundle exec rails console
```

```ruby
User.create!(
  email: 'yourname@uc.edu',
  password: 'securepassword',
  password_confirmation: 'securepassword'
)
```

**Test server only:** When `db:seed` (or `rails users:seed_test_user`) is run on the **test** server (`libappstest.libraries.uc.edu`), a test user is created: `test@example.com` / `password`. This user is **never** created on production (`libapps.libraries.uc.edu`). See [User management](#user-management) below.

---

## Running locally

Start MySQL (if not already running):

```bash
brew services start mysql
```

Start the Rails server:

```bash
bundle exec rails server
```

Open [http://localhost:3000](http://localhost:3000) in your browser.

For live JavaScript/asset reload during development, in a second terminal:

```bash
bin/shakapacker-dev-server
```

---

## Running tests

```bash
bundle exec rspec
```

Test suite uses SQLite (see `config/database.yml` test configuration).

---

## Optional: nvm hook

To automatically switch to the correct Node version when entering the project directory, add this to your shell config (e.g. `.zshrc`):

```bash
# Auto-load node version from .nvmrc if present
autoload -U add-zsh-hook

load-nvmrc() {
  if nvm --version &> /dev/null; then
    if [ -f .nvmrc ]; then
      nvm use &> /dev/null
    fi
  fi
}

add-zsh-hook chpwd load-nvmrc
load-nvmrc
```

---

## User management

You can create and manage users without using the Rails console. **Run these commands in your terminal** (not inside `rails console`).

| Task | Command |
|------|--------|
| Create or update any user | `EMAIL=someone@uc.edu PASSWORD=yourpassword bundle exec rails users:create` |
| Ensure test user on test server only | `bundle exec rails users:seed_test_user` |
| Same, **on server** (use MySQL) | `RAILS_ENV=production bundle exec rails users:seed_test_user` (or `RAILS_ENV=qa` on QA) |

- **`users:create`** — Replace `someone@uc.edu` and `yourpassword` with the real email and password. Use this to add a new login or reset a user’s password (e.g. on a server where you can’t run the console). On the server, use `RAILS_ENV=production` (or `qa`) so the app uses MySQL: `RAILS_ENV=production EMAIL=... PASSWORD=... bundle exec rails users:create`.
- **`users:seed_test_user`** — Creates or resets the test login `test@example.com` / `password`. It only runs on the test server (hostname contains `libappstest`); on production it does nothing. Run this on the test server after deploy if you need that test account. **On the server, set `RAILS_ENV`** so the app uses MySQL (e.g. `RAILS_ENV=production bundle exec rails users:seed_test_user` or `RAILS_ENV=qa` for QA).

**Test user on test server:** When you run `db:seed` or `users:seed_test_user` on **libappstest.libraries.uc.edu**, the app creates (or resets) `test@example.com` with password `password`. This is **skipped** on production (libapps.libraries.uc.edu) so that login never exists there. If your server hostname differs, you can force creation with `SEED_TEST_USER=true bundle exec rails users:seed_test_user`.

---

## Troubleshooting

**MySQL connection:** Ensure MySQL is running (`brew services start mysql`). The app expects a database and config as in `config/database.yml` (use `config/database.yml.example` as a template if the file is not committed).

**`Failed to build gem native extension` for mysql2:** Check that:

- `zstd` is installed (`brew install zstd`)
- You are using Ruby 4.0.10 (`rbenv local 4.0.10`)
- The Bundler mysql2 config points to your MySQL install (e.g. `bundle config build.mysql2 --with-mysql-config=/opt/homebrew/opt/mysql/bin/mysql_config` for Homebrew on Apple Silicon)

**Environment variables:** The app uses [dotenv-rails](https://github.com/bkeepers/dotenv). Copy or create `.env.development` and `.env.test` as needed (see existing examples in the repo if present). For client-visible values in JavaScript (none are used today), prefer `SHAKAPACKER_PUBLIC_*` env vars or an explicit allowlist via `SHAKAPACKER_ENV_VARS` as described in the Shakapacker v9 docs.

**Shakapacker & future SWC option:** Shakapacker is currently configured for webpack 5 with Babel (`javascript_transpiler: 'babel'` in `config/shakapacker.yml`). A future optimization task could switch to SWC by changing `javascript_transpiler` to `"swc"` and adding `@swc/core` and `swc-loader`, following the official v9 upgrade guide.
