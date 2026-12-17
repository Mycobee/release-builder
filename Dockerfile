# All the programs that bin/build.sh needs. Use bin/docker-build.sh to run it.
FROM debian:trixie-slim

ARG NVM_VERSION=v0.42.0
ARG GIT_FLOW_NEXT_VERSION=v2.1.0

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
		ca-certificates \
		curl \
		git \
		gnupg \
		imagemagick \
		perl \
		php-cli \
		pinentry-curses \
		sed \
		xz-utils \
	&& rm -rf /var/lib/apt/lists/*

# git-flow-next, checked against the release checksums
RUN cd /tmp \
	&& file="git-flow-next-$GIT_FLOW_NEXT_VERSION-linux-amd64.tar.gz" \
	&& url="https://github.com/gittower/git-flow-next/releases/download/$GIT_FLOW_NEXT_VERSION" \
	&& curl -fsSLO "$url/$file" \
	&& curl -fsSLO "$url/git-flow-next-$GIT_FLOW_NEXT_VERSION-checksums.txt" \
	&& grep "$file" "git-flow-next-$GIT_FLOW_NEXT_VERSION-checksums.txt" | sha256sum -c - \
	&& tar -xzf "$file" -C /usr/local/bin git-flow \
	&& rm -f /tmp/git-flow-next-*

# The container runs as your user ID, so HOME must be writable by anyone.
# build.sh loads ~/.nvm/nvm.sh and installs the Node version from .nvmrc.
ENV HOME=/home/builder
RUN mkdir -p "$HOME" \
	&& curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_VERSION/install.sh" \
		| PROFILE=/dev/null bash \
	&& chmod -R a+rwX "$HOME"

# The mounted repositories belong to your user, not to the container user
RUN git config --system --add safe.directory '*'
