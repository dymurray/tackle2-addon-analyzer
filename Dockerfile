FROM registry.access.redhat.com/ubi10/go-toolset:latest as addon
ENV GOPATH=$APP_ROOT
COPY --chown=1001:0 . .
RUN make cmd

FROM registry.access.redhat.com/ubi9/ubi:latest as curl-builder
RUN dnf -y install gcc make openssl-devel zlib-devel && dnf clean all
ADD https://curl.se/download/curl-8.12.1.tar.gz /tmp/curl.tar.gz
WORKDIR /tmp
RUN tar xzf curl.tar.gz && \
 cd curl-8.12.1 && \
 ./configure --with-openssl --prefix=/usr/local && \
 make && make install

FROM quay.io/konveyor/analyzer-lsp:latest
USER root
RUN microdnf -y install \
 glibc-langpack-en \
 openssh-clients \
 subversion \
 git \
 tar
COPY --from=curl-builder /usr/local/bin/curl /usr/local/bin/curl
COPY --from=curl-builder /usr/local/lib/libcurl* /usr/local/lib/
ENV LD_LIBRARY_PATH=/usr/local/lib
RUN sed -i 's/^LANG=.*/LANG="en_US.utf8"/' /etc/locale.conf
ENV LANG=en_US.utf8
RUN echo "addon:x:1001:1001:addon user:/addon:/sbin/nologin" >> /etc/passwd
RUN echo -e "StrictHostKeyChecking no" \
 "\nUserKnownHostsFile /dev/null" > /etc/ssh/ssh_config.d/99-konveyor.conf
ENV HOME=/addon ADDON=/addon
WORKDIR /addon
ARG GOPATH=/opt/app-root
COPY --from=addon $GOPATH/src/bin/addon /usr/bin
ENTRYPOINT ["/usr/bin/addon"]
