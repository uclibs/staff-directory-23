# frozen_string_literal: true

set :application, 'staff-directory-23'
set :repo_url, 'https://github.com/uclibs/staff-directory-23.git'

set :rbenv_type, :user
set :rbenv_ruby, File.read(File.expand_path('../.ruby-version', __dir__)).strip
set :rbenv_map_bins, %w[rake gem bundle ruby rails]
set :rbenv_roles, :all

# Set NODE_OPTIONS for all Capistrano-run commands
set :default_env, fetch(:default_env, {}).merge(
  'NODE_OPTIONS' => '--openssl-legacy-provider'
)

task :shared_db do
  on roles(:all) do
    execute "mkdir -p #{fetch(:deploy_to)}/shared/db/ && touch #{fetch(:deploy_to)}/shared/db/development.sqlite3"
    execute "mkdir -p #{fetch(:deploy_to)}/static"
    execute "cp #{fetch(:deploy_to)}/static/.env.development #{fetch(:release_path)}/ || true"
  end
end

task :init_local do
  on roles(:all) do
    execute "cd #{fetch(:release_path)} && bundle config path 'vendor/bundle' --local"
    execute "cd #{fetch(:release_path)} && bundle config set force_ruby_platform true --local"
  end
end

task :start_local do
  on roles(:all) do
    execute "export PATH=$PATH:/usr/local/bin && cd #{fetch(:release_path)}/scripts && source start_local.sh"
    execute "mkdir -p #{fetch(:deploy_to)}/static"
  end
end

task :init_qp do
  on roles(:all) do
    execute "gem install bundler -v $(tail -n1 #{fetch(:release_path)}/Gemfile.lock)"
    execute "cd #{fetch(:release_path)} && bundle config path 'vendor/bundle' --local"
    execute "cd #{fetch(:release_path)} && bundle config set force_ruby_platform true --local"
    execute "mkdir -p #{fetch(:deploy_to)}/static"
    execute "cp #{fetch(:deploy_to)}/static/.env.production.local #{fetch(:release_path)}/ || true"
  end
end

task :start_qp do
  on roles(:all) do
    execute "cd #{fetch(:release_path)}/ && chmod a+x scripts/* && source scripts/start_qp.sh"
  end
end

task :ruby_update_check do
  on roles(:all) do
    # rbenv:validate exits when the version directory is missing, and it runs
    # before the release exists. Send this script with the local .ruby-version
    # so a missing Ruby is installed first. SSHKit joins every line with ';',
    # so drop blanks and keep '#' comments out of the script: a blank line
    # becomes ';;', and a comment would skip the rest of the command.
    script = File.read(File.expand_path('../scripts/check_ruby.sh', __dir__))
    script = script.sub(/\A#!.*\n/, '').lines.map(&:strip).reject(&:empty?).join('; ')
    execute "export RBENV_ROOT=#{fetch(:rbenv_path)} RUBY_VERSION=#{fetch(:rbenv_ruby)}; #{script}"
  end
end

namespace :deploy do
  desc 'Precompile assets'
  task :precompile_assets do
    on roles(:app) do
      within release_path do
        # We still run Rails `assets:precompile` here (Sprockets/static assets).
        # Setting SHAKAPACKER_PRECOMPILE=false skips only Shakapacker's extra JS
        # compile hook because JS is already built in yarn:build.
        with rails_env: fetch(:rails_env), SHAKAPACKER_PRECOMPILE: 'false' do
          execute :rake, 'assets:precompile'
        end
      end
    end
  end
end

after 'git:create_release', 'nvm:load'
after 'nvm:load', 'nvm:setup'
before 'deploy:starting', 'deploy:confirmation'
after 'deploy:updated', 'yarn:build'
after 'yarn:build', 'deploy:precompile_assets'
