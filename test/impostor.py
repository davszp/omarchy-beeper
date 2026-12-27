#!/usr/bin/python3 -I
# Waits on Beeper's port as another program would, and says what it is told.
import socket
server = socket.create_server(("127.0.0.1", 23373))
while True:
    peer, _ = server.accept()
    print("connected, then:", peer.recv(4096), flush=True)
