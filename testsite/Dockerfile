# A web server on the FortiGate's WAN side, standing in for the Internet in the lab's checks.
FROM busybox:1.37

COPY start.sh /start.sh
EXPOSE 80
CMD ["sh", "/start.sh"]
