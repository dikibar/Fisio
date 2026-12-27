/// Where small records are kept. Data/ provides files; a name may contain a folder, like "sets/1".
nonisolated protocol Storage {
    func read<Value: Decodable>(_ type: Value.Type, _ name: String) -> Value?
    func write(_ value: some Encodable, _ name: String) throws
    func remove(_ name: String) throws
    func names(in folder: String) -> [String]
}

nonisolated extension Storage {
    func readAll<Value: Decodable>(_ type: Value.Type, in folder: String) -> [Value] {
        names(in: folder).compactMap { read(type, "\(folder)/\($0)") }
    }
}
