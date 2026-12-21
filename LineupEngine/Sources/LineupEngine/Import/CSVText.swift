/// Text in comma-separated values, split into records of fields.
enum CSVText {
    /// RFC 4180: quoted fields, `""` for a quote inside one, records ended by `\n` or `\r\n`. Blank lines come back as
    /// one empty field; a missing last newline is allowed; a leading byte-order mark is dropped.
    static func records(_ text: String) -> [[String]] {
        var records: [[String]] = []
        var record: [String] = []
        var field = ""
        var quoted = false
        var pending = false  // a record has begun (so a last line without a newline still counts)
        let characters = Array(text.unicodeScalars.drop(while: { $0 == "\u{FEFF}" }))
        var index = 0
        func endRecord() {
            record.append(field)
            records.append(record)
            record = []
            field = ""
            pending = false
        }
        while index < characters.count {
            let c = characters[index]
            if quoted {
                if c == "\"" {
                    if index + 1 < characters.count, characters[index + 1] == "\"" {
                        field.unicodeScalars.append(c)
                        index += 1
                    } else {
                        quoted = false
                    }
                } else {
                    field.unicodeScalars.append(c)
                }
            } else {
                switch c {
                case "\"": quoted = true; pending = true
                case ",": record.append(field); field = ""; pending = true
                case "\r":
                    if index + 1 < characters.count, characters[index + 1] == "\n" { index += 1 }
                    endRecord()
                case "\n": endRecord()
                default: field.unicodeScalars.append(c); pending = true
                }
            }
            index += 1
        }
        if pending { endRecord() }
        return records
    }
}
