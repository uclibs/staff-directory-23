#!/bin/bash
set -euo pipefail

if [ -z "${RUBY_VERSION:-}" ]; then RUBY_VERSION=$(sed 's/^ruby-//' .ruby-version)
fi
RBENV_ROOT="${RBENV_ROOT:-$HOME/.rbenv}"
export PATH="${RBENV_ROOT}/bin:${PATH}"

if "${RBENV_ROOT}/bin/rbenv" versions --bare | grep -qx "${RUBY_VERSION}"; then echo "Ruby ${RUBY_VERSION} is installed"
else plugin="${RBENV_ROOT}/plugins/ruby-build"
  if [ -d "${plugin}/.git" ]; then git -C "${plugin}" pull --ff-only
  fi
  RUBY_CONFIGURE_OPTS="--disable-dtrace" "${RBENV_ROOT}/bin/rbenv" install "${RUBY_VERSION}"
fi
