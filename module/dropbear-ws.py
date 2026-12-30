#!/usr/bin/env python3
# Proxy SSH WebSocket (TOM TUNNEL)
import getopt, select, socket, sys, threading

LISTEN_ADDR = '0.0.0.0'
LISTEN_PORT = 8880
TARGET = ('127.0.0.1', 109)
BUF = 65536
MAX_HEAD = 65536
RESPONSE = (b'HTTP/1.1 101 Switching Protocols\r\n'
            b'Upgrade: websocket\r\nConnection: Upgrade\r\n\r\n')


def handle(client):
    target = None
    try:
        client.settimeout(60)
        head = b''
        while b'\r\n\r\n' not in head:
            data = client.recv(BUF)
            if not data or len(head) > MAX_HEAD:
                return
            head += data
        target = socket.create_connection(TARGET, timeout=10)
        client.sendall(RESPONSE)
        client.settimeout(None)
        target.settimeout(None)
        for s in (client, target):
            s.setsockopt(socket.SOL_SOCKET, socket.SO_KEEPALIVE, 1)

        # Les payloads fractionnés ([split]) envoient du HTTP en plus :
        # on l'ignore jusqu'à la bannière "SSH-" du client.
        pending = head.split(b'\r\n\r\n', 1)[1]
        started = False

        def to_target(data):
            nonlocal pending, started
            if started:
                target.sendall(data)
                return True
            pending += data
            i = pending.find(b'SSH-')
            if i >= 0:
                target.sendall(pending[i:])
                pending, started = b'', True
            return len(pending) <= MAX_HEAD

        if not to_target(b''):
            return
        poller = select.poll()
        socks = {client.fileno(): client, target.fileno(): target}
        for fd in socks:
            poller.register(fd, select.POLLIN)
        while True:
            for fd, _ in poller.poll():
                data = socks[fd].recv(BUF)
                if not data:
                    return
                if socks[fd] is target:
                    client.sendall(data)
                elif not to_target(data):
                    return
    except OSError as e:
        print(f'erreur: {e}', flush=True)
    finally:
        client.close()
        if target:
            target.close()


def main():
    addr, port = LISTEN_ADDR, LISTEN_PORT
    args = sys.argv[1:]
    if len(args) == 1 and args[0].isdigit():
        port = int(args[0])
    for opt, val in getopt.getopt(args, 'b:p:', ['bind=', 'port='])[0]:
        if opt in ('-b', '--bind'):
            addr = val
        else:
            port = int(val)
    with socket.socket() as srv:
        srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        srv.bind((addr, port))
        srv.listen(512)
        print(f'ecoute sur {addr}:{port} -> {TARGET[0]}:{TARGET[1]}', flush=True)
        while True:
            client, _ = srv.accept()
            threading.Thread(target=handle, args=(client,), daemon=True).start()


if __name__ == '__main__':
    main()
