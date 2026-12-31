# HTTP/1.1 for Liyana

Messages, a client and a server for HTTP/1.1, with and without TLS. This is a package for the programming language [Liyana](https://github.com/keaz/aicore).

**Status:** before version 1.0, a new minor version can change the public functions.

## Use it

```toml
[dependencies]
http = { git = "https://github.com/keaz/aicore-http", tag = "v0.1.0" }
```

A server answers each request with a function:

```liyana
import http;
import http.server;
import std.net;

fn main() -> Int effects { concurrency, net, time } capabilities { concurrency, net, time } {
    let Ok(listener) = net.tcp_listen("127.0.0.1:8080") else { return 1; };
    let served = server.serve(listener, server.default_config(), |request: Request| -> Response {
        if request.path == "/hello" {
            http.text(200, f"hello {request.query_value("name").unwrap_or("world")}")
        } else {
            http.empty(404)
        }
    });
    if served.is_ok() { 0 } else { 1 }
}
```

A client sends one request, or many over one connection:

```liyana
let response = client.get("http://127.0.0.1:8080/hello?name=Ann", client.default_config())?;

let mut connection = client.connect("http://127.0.0.1:8080", client.default_config())?;
let first = connection.send(http.request("GET", "/hello"))?;
let second = connection.send(http.request("POST", "/data").with_body("text/plain", body))?;
```

| Example | Shows |
|---|---|
| [`examples/hello.liy`](examples/hello.liy) | a server and a client, a query, two headers with one name |
| [`examples/streaming.liy`](examples/streaming.liy) | a body and an answer that are never in the memory as a whole |
| [`examples/tls.liy`](examples/tls.liy) | a server and a client with TLS |

## The server

There are three ways to use it. For TLS there are `server.serve_tls` and `server.serve_exchanges_tls`.

| Function | The handler |
|---|---|
| `server.serve` | `Fn(Request) -> Response`. The request has its body already |
| `server.serve_exchanges` | `Fn(Exchange) -> ()`. The handler reads the body and writes the answer itself, in parts when it wants to |
| `server.serve_connection` | like `serve`, for one stream that the program accepted itself |

- Each connection has a task of its own, so a slow client does not hold the others.
- Connections stay open between requests, for HTTP/1.0 too when the client asks for it.
- A handler that panics gives the status 500 and ends its connection. The server goes on.
- `config.stop` takes a flag from `server.new_stop()`. After `stop()` the server takes no new client, waits for the requests that run, and returns.
- A body is bytes. `Response` can have several headers with one name, for example `set-cookie`.

### Limits

`server.default_config()` has these values. A program can change each one. All times are in milliseconds.

| Field | Default | Meaning | The client gets |
|---|---|---|---|
| `limits.line_bytes` | 8192 | the first line of a request | 414 |
| `limits.head_bytes` | 32768 | all headers together | 431 |
| `limits.header_count` | 128 | the number of headers | 431 |
| `limits.body_bytes` | 1048576 | the body, also when it comes in chunks | 413 |
| `connections` | 1024 | connections at one time | it waits |
| `idle_ms` | 60000 | an open connection without a request | the end of the connection |
| `head_ms` | 10000 | from the first byte of a request to the end of its head; the handshake of TLS | 408 |
| `body_ms` | 30000 | all waits for one body together | 408 |
| `write_ms` | 30000 | the time to take 64 KiB of an answer | the end of the connection |
| `stop_ms` | 10000 | how long `serve` waits after `stop` | |

A connection needs a thread and about 40 KiB of memory.

### What the server refuses

Two programs must not read one request in two ways. So the server answers with 400 and ends the connection for: `content-length` together with `transfer-encoding`, two `content-length`, a length that is not only digits, a line feed without a carriage return, a control character in a header, a blank before the colon, a header that goes on in the next line, a request without exactly one `host`, and a chunk that does not have its size. `transfer-encoding` can only be `chunked`; everything else gives 501.

A program cannot send such a message either. One function writes all headers: of an answer, of an answer in parts, and of a request of the client. It refuses a name with a character that is not allowed, and a value with a carriage return, a line feed, a zero byte or another control character. So a value from a request can never add a header or a second message. With `serve`, such a header is a panic of the handler, and the client gets 500. `content-length` and `transfer-encoding` come from the package only, and a request has at most one `host`. The package sends no trailers.

## The client

- `client.connect` and `client.connect_tls` open one connection. `send` uses it again and again.
- `Client.is_open` says whether another request is possible.
- `client.get` and `client.get_tls` open a connection for one request.
- With TLS the certificate has to be valid for the host in the address.
- A URL has the form `http://host:port/path?query`. The port, the path and the query can be absent. The client refuses a URL with a user name (`user@host`), with a host that has other characters than letters, digits, `.`, `-` and `_`, and with a character that has to be percent-encoded. An address of IPv6 is in brackets: `http://[::1]:8080/`.

## What it does not do

- HTTP/2, HTTP/3, WebSocket and compression.
- The client follows no redirects, stores no cookies and has no pool of connections.
- The server sends no header `date`. Add it in the handler when you need it.
- Finding the handler for a path is the work of a router, for example the package [routing](https://github.com/keaz/aicore-routing).

## Rules

- The package is written in Liyana. It has no intrinsic function and no C code.
- It has tests and examples. `./ci.sh` runs all checks. It needs `openssl` for a certificate.
- When it needs something that only the compiler or `std` can give, the general feature gets an issue in the compiler repository.

## License

Apache License 2.0 ([LICENSE-APACHE](LICENSE-APACHE)) or MIT license ([LICENSE-MIT](LICENSE-MIT)), as you choose.
