FROM scratch
ADD immortalwrt-onecloud-rootfs.tar.gz /
CMD ["/usr/bin/docker-entrypoint.sh"]
