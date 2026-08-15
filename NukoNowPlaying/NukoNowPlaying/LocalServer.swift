import Foundation
import Network

final class LocalServer {

    private let port: NWEndpoint.Port = 8765
    private var listener: NWListener?

    private let onTrack: (TrackInfo) -> Void

    init(
        onTrack: @escaping (TrackInfo) -> Void
    ) {
        self.onTrack = onTrack
    }

    func start() {

        do {
            listener = try NWListener(
                using: .tcp,
                on: port
            )

            listener?.stateUpdateHandler = { state in

                switch state {

                case .ready:
                    print(
                        "Now Playing server listening on:",
                        "http://127.0.0.1:8765"
                    )

                case .failed(let error):
                    print(
                        "Now Playing server failed:",
                        error
                    )

                case .cancelled:
                    print(
                        "Now Playing server stopped"
                    )

                default:
                    break
                }
            }

            listener?.newConnectionHandler = {
                [weak self] connection in

                self?.handle(connection)
            }

            listener?.start(
                queue: .global(
                    qos: .userInitiated
                )
            )

        } catch {

            print(
                "Could not start Now Playing server:",
                error
            )
        }
    }

    func stop() {

        listener?.cancel()
        listener = nil
    }

    private func handle(
        _ connection: NWConnection
    ) {

        connection.start(
            queue: .global(
                qos: .userInitiated
            )
        )

        receive(
            connection,
            buffer: Data()
        )
    }

    private func receive(
        _ connection: NWConnection,
        buffer: Data
    ) {

        connection.receive(
            minimumIncompleteLength: 1,
            maximumLength: 65_536
        ) {
            [weak self]
            data,
            _,
            isComplete,
            error in

            var buffer = buffer

            if let data {
                buffer.append(data)
            }

            if let error {

                print(
                    "Connection receive error:",
                    error
                )

                connection.cancel()
                return
            }

            // HTTPヘッダーの終端を探す
            let headerSeparator =
                Data("\r\n\r\n".utf8)

            if let headerRange =
                buffer.range(
                    of: headerSeparator
                ) {

                let headerData =
                    buffer.subdata(
                        in: 0..<headerRange.lowerBound
                    )

                guard
                    let header =
                        String(
                            data: headerData,
                            encoding: .utf8
                        )
                else {
                    connection.cancel()
                    return
                }

                let bodyStart =
                    headerRange.upperBound

                let contentLength =
                    self?.contentLength(
                        from: header
                    ) ?? 0

                let bodyLength =
                    buffer.count - bodyStart

                // bodyがまだ全部届いていない
                if bodyLength < contentLength {

                    if isComplete {
                        connection.cancel()
                        return
                    }

                    self?.receive(
                        connection,
                        buffer: buffer
                    )

                    return
                }

                let end =
                    bodyStart + contentLength

                let bodyData =
                    buffer.subdata(
                        in: bodyStart..<end
                    )

                self?.processRequest(
                    header: header,
                    body: bodyData,
                    connection: connection
                )

                return
            }

            // ヘッダーがまだ全部届いていない
            if !isComplete {

                self?.receive(
                    connection,
                    buffer: buffer
                )

                return
            }

            connection.cancel()
        }
    }

    private func contentLength(
        from header: String
    ) -> Int {

        for line in header.components(
            separatedBy: "\r\n"
        ) {

            let lower =
                line.lowercased()

            if lower.hasPrefix(
                "content-length:"
            ) {

                let value =
                    line
                        .split(
                            separator: ":",
                            maxSplits: 1
                        )
                        .last?
                        .trimmingCharacters(
                            in: .whitespaces
                        )

                return Int(value ?? "") ?? 0
            }
        }

        return 0
    }

    private func processRequest(
        header: String,
        body: Data,
        connection: NWConnection
    ) {

        let lines =
            header.components(
                separatedBy: "\r\n"
            )

        let firstLine =
            lines.first ?? ""

        print(
            "HTTP request:",
            firstLine
        )

        // --------------------------------
        // CORS / Private Network Access
        // --------------------------------

        if firstLine.hasPrefix(
            "OPTIONS "
        ) {

            print(
                "CORS preflight received"
            )

            sendResponse(
                connection,
                status: "204 No Content",
                body: "",
                extraHeaders: [
                    "Access-Control-Allow-Origin": "*",
                    "Access-Control-Allow-Methods": "POST, OPTIONS",
                    "Access-Control-Allow-Headers": "Content-Type",
                    "Access-Control-Allow-Private-Network": "true",
                    "Access-Control-Max-Age": "86400"
                ]
            )

            return
        }

        // --------------------------------
        // Track endpoint
        // --------------------------------

        guard
            firstLine.hasPrefix(
                "POST /track "
            )
        else {

            sendResponse(
                connection,
                status: "404 Not Found",
                body: "Not Found"
            )

            return
        }

        print(
            "Track POST received"
        )

        // --------------------------------
        // JSON decode
        // --------------------------------
        
        print(
            "Received /track:",
            String(
                data: body,
                encoding: .utf8
            ) ?? "<invalid utf8>"
        )
        
        guard
            let track =
                try? JSONDecoder().decode(
                    TrackInfo.self,
                    from: body
                )
        else {

            print(
                "Invalid TrackInfo JSON:",
                String(
                    data: body,
                    encoding: .utf8
                ) ?? "<invalid utf8>"
            )

            sendResponse(
                connection,
                status: "400 Bad Request",
                body: "Invalid JSON"
            )

            return
        }

        print(
            "Track received:",
            track.title,
            "-",
            track.artist,
            "playing:",
            track.isPlaying
        )

        onTrack(track)

        sendResponse(
            connection,
            status: "200 OK",
            body: "ok"
        )
    }

    private func sendResponse(
        _ connection: NWConnection,
        status: String,
        body: String,
        extraHeaders: [String: String] = [:]
    ) {

        var response =
            "HTTP/1.1 \(status)\r\n"

        // CORS
        response +=
            "Access-Control-Allow-Origin: *\r\n"

        response +=
            "Access-Control-Allow-Methods: POST, OPTIONS\r\n"

        response +=
            "Access-Control-Allow-Headers: Content-Type\r\n"

        // Chrome Private Network Access
        response +=
            "Access-Control-Allow-Private-Network: true\r\n"

        // キャッシュ無効化
        response +=
            "Cache-Control: no-store\r\n"

        // Content-Type
        response +=
            "Content-Type: text/plain; charset=utf-8\r\n"

        for (
            key,
            value
        ) in extraHeaders {

            response +=
                "\(key): \(value)\r\n"
        }

        response +=
            "Content-Length: \(body.utf8.count)\r\n"

        response +=
            "Connection: close\r\n"

        response +=
            "\r\n"

        response += body

        let responseData =
            response.data(
                using: .utf8
            )!

        connection.send(
            content: responseData,
            completion:
                .contentProcessed {
                    error in

                    if let error {
                        print(
                            "Response send error:",
                            error
                        )
                    }

                    connection.cancel()
                }
        )
    }
}
