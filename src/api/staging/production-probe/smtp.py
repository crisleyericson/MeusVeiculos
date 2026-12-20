import socket, ssl
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.load_cert_chain('/tls/smtp.crt', '/tls/smtp.key')
listener = socket.socket()
listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
listener.bind(('0.0.0.0', 2525))
listener.listen(5)
while True:
    conn, _ = listener.accept()
    try:
        f = conn.makefile('rwb', buffering=0)
        f.write(b'220 test ESMTP\r\n')
        tls = False
        data = False
        while line := f.readline():
            cmd = line.strip().upper()
            if data:
                if cmd == b'.':
                    data = False
                    with open('/output/delivered', 'w') as marker: marker.write('STARTTLS delivery completed')
                    f.write(b'250 accepted\r\n')
            elif cmd.startswith((b'EHLO', b'HELO')):
                f.write(b'250-test\r\n250-STARTTLS\r\n250 AUTH PLAIN\r\n' if not tls else b'250-test\r\n250 AUTH PLAIN\r\n')
            elif cmd == b'STARTTLS':
                f.write(b'220 begin TLS\r\n'); f.close(); conn = ctx.wrap_socket(conn, server_side=True); f = conn.makefile('rwb', buffering=0); tls = True
            elif not tls: f.write(b'530 TLS required\r\n')
            elif cmd.startswith(b'AUTH PLAIN'): f.write(b'235 authenticated\r\n')
            elif cmd.startswith((b'MAIL FROM:', b'RCPT TO:')): f.write(b'250 accepted\r\n')
            elif cmd == b'DATA': data = True; f.write(b'354 continue\r\n')
            elif cmd == b'QUIT': f.write(b'221 bye\r\n'); break
            else: f.write(b'250 ok\r\n')
    except Exception as exc: print(type(exc).__name__, flush=True)
    finally: conn.close()
