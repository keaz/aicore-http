# Changelog

## Not released yet

- The files of the package have the names of Liyana, the new name of the language: `.liy` and `liyana.toml`. A program with the former names can use the package too, with Liyana 0.3.0 or newer.

## 0.1.0 (2026-12-26)

- Messages: `Request`, `Response`, `Headers`, query and percent encoding.
- A server for HTTP/1.1 and HTTP/1.0 with limits and timeouts: `serve`, `serve_exchanges`, `serve_connection`, and the same with TLS.
- A client with connections that stay open, with and without TLS.
- It takes the place of `std.http` and `std.http_server`. The main differences:
  - a body is `Bytes`, and an answer can have several headers with one name;
  - a request and an answer can come and go in parts with `Exchange`;
  - the server refuses requests that two programs could read in two ways;
  - the limits are in `ServerConfig` and not in environment variables.
