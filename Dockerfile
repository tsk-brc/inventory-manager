# syntax=docker/dockerfile:1

# アプリで使っているRubyのバージョンと合わせる。Rubyを上げるときはここも変える
ARG RUBY_VERSION=4.0.10

FROM docker.io/library/ruby:$RUBY_VERSION-slim AS base

WORKDIR /rails

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y git libpq5 libyaml-0-2 postgresql-client && \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives

FROM base AS build

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential libpq-dev libyaml-dev pkg-config && \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives

COPY Gemfile Gemfile.lock ./
RUN bundle install && \
    rm -rf ~/.bundle/ /usr/local/bundle/ruby/*/cache /usr/local/bundle/ruby/*/bundler/gems/*/.git

FROM base

COPY --from=build /usr/local/bundle /usr/local/bundle
COPY . .

# ホストと共有している場所にpidファイルを置くと、手元のbin/rails serverがそれを見て起動済みと判断し、立ち上がらなくなる
ENV PIDFILE=/tmp/server.pid

ENTRYPOINT ["/rails/bin/docker-entrypoint"]

EXPOSE 3000
# 既定ではlocalhostでしか待ち受けず、コンテナの外のブラウザからつながらない
CMD ["./bin/rails", "server", "-b", "0.0.0.0"]
