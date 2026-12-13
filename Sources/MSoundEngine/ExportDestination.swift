import Foundation

/// Captures the file the save panel allowed the user to replace, if any.
public struct ExportDestination: Sendable {
    public let url: URL
    private let existing: FileState?
    public var replacesExistingFile: Bool { existing != nil }
    private static let placementLock = NSLock()

    public init(url: URL) throws {
        self.url = url
        existing = try Self.fileState(at: url)
    }

    func place(_ temporary: URL, token: CancelToken?) throws -> URL {
        Self.placementLock.lock()
        defer { Self.placementLock.unlock() }
        if Task.isCancelled || token?.isCancelled == true { throw ConvertError.cancelled }
        guard try Self.fileState(at: url) == existing else { throw ConvertError.destinationChanged }
        if existing == nil {
            try FileManager.default.moveItem(at: temporary, to: url)
        } else {
            // Both files are in the same directory. rename replaces atomically and leaves the old file on failure.
            guard rename(temporary.path, url.path) == 0 else {
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }
        }
        return url
    }

    private struct FileState: Equatable, Sendable {
        let device: Int64?
        let inode: Int64?
        let size: Int64?
        let modified: Date?
    }

    private static func fileState(at url: URL) throws -> FileState? {
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            guard attributes[.type] as? FileAttributeType == .typeRegular else {
                throw ConvertError.destinationChanged
            }
            return FileState(device: attributes[.systemNumber] as? Int64, inode: attributes[.systemFileNumber] as? Int64,
                             size: attributes[.size] as? Int64, modified: attributes[.modificationDate] as? Date)
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        } catch CocoaError.fileNoSuchFile {
            return nil
        }
    }
}
