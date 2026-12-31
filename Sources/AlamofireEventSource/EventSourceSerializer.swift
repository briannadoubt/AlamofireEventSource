//
//  EventSourceSerializer.swift
//  AlamofireEventSource
//
//  Created by Daniel Clelland on 7/08/20.
//

import Foundation
import Alamofire

public class EventSourceSerializer: DataStreamSerializer {
    
    public static let doubleNewlineDelimiter = "\n\n".data(using: .utf8)!
    public let delimiter: Data
    private var buffer = Data()
    private var skipNextLineFeed = false
    
    public init(delimiter: Data = doubleNewlineDelimiter) {
        self.delimiter = delimiter
    }
    
    public func serialize(_ data: Data) throws -> [EventSourceMessage] {
        if delimiter == Self.doubleNewlineDelimiter {
            appendEventStreamData(data)
        } else {
            buffer.append(data)
        }
        return extractMessagesFromBuffer().compactMap(EventSourceMessage.init(parsing:))
    }

    /// SSE permits LF, CRLF, and CR line endings. Normalize them before
    /// framing and parsing, remembering CR across chunks so a split CRLF
    /// is never mistaken for two line endings. Custom delimiters remain raw.
    private func appendEventStreamData(_ data: Data) {
        if !skipNextLineFeed && !data.contains(0x0D) {
            buffer.append(data)
            return
        }

        for byte in data {
            if skipNextLineFeed {
                skipNextLineFeed = false
                if byte == 0x0A { continue }
            }
            if byte == 0x0D {
                buffer.append(0x0A)
                skipNextLineFeed = true
            } else {
                buffer.append(byte)
            }
        }
    }

    private func extractMessagesFromBuffer() -> [String] {
        var messages = [String]()
        var searchRange: Range<Data.Index> = buffer.startIndex..<buffer.endIndex
        while let delimiterRange = buffer.range(of: delimiter, in: searchRange) {
            let subdata = buffer.subdata(in: searchRange.startIndex..<delimiterRange.endIndex)
            if let message = String(bytes: subdata, encoding: .utf8) {
                messages.append(message)
            }
            searchRange = delimiterRange.endIndex..<buffer.endIndex
        }
        buffer.removeSubrange(buffer.startIndex..<searchRange.startIndex)
        return messages
    }
}
