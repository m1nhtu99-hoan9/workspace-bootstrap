#!/bin/sh
# Root, because the mounted socket belongs to root; the agent runs as another user.
exec socat TCP-LISTEN:4000,bind=127.0.0.1,fork,reuseaddr UNIX-CONNECT:/run/broker.sock
