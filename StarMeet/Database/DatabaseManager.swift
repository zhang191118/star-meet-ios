import Foundation
import SQLite3

// MARK: - 数据库管理器
class DatabaseManager {
    static let shared = DatabaseManager()

    private var db: OpaquePointer?
    private let dbName = "starmeet.db"

    private init() {
        openDatabase()
        createTables()
    }

    deinit {
        sqlite3_close(db)
    }

    // MARK: - 打开数据库
    private func openDatabase() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dbPath = documentsPath.appendingPathComponent(dbName).path

        if sqlite3_open(dbPath, &db) != SQLITE_OK {
            print("数据库打开失败")
        }
    }

    // MARK: - 创建表
    private func createTables() {
        // 聊天记录表
        let createMessageTable = """
        CREATE TABLE IF NOT EXISTS messages (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            message_id TEXT UNIQUE NOT NULL,
            session_id TEXT NOT NULL,
            character_id TEXT NOT NULL,
            user_id TEXT NOT NULL,
            role TEXT NOT NULL,
            content TEXT NOT NULL,
            message_type TEXT DEFAULT 'text',
            user_emotion TEXT,
            reply_emotion TEXT,
            voice_url TEXT,
            voice_duration REAL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER
        );
        """

        // 会话表
        let createSessionTable = """
        CREATE TABLE IF NOT EXISTS sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_id TEXT UNIQUE NOT NULL,
            user_id TEXT NOT NULL,
            character_id TEXT NOT NULL,
            last_message TEXT,
            last_message_at INTEGER,
            unread_count INTEGER DEFAULT 0,
            is_pinned INTEGER DEFAULT 0,
            created_at INTEGER NOT NULL,
            updated_at INTEGER
        );
        """

        // 角色缓存表
        let createCharacterTable = """
        CREATE TABLE IF NOT EXISTS characters (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            character_id TEXT UNIQUE NOT NULL,
            user_id TEXT NOT NULL,
            name TEXT NOT NULL,
            gender TEXT DEFAULT 'female',
            age INTEGER DEFAULT 22,
            personality TEXT,
            occupation TEXT,
            background TEXT,
            avatar TEXT,
            relationship TEXT DEFAULT '恋人',
            interaction_style TEXT DEFAULT '撒娇型',
            system_prompt TEXT,
            affection INTEGER DEFAULT 0,
            chat_count INTEGER DEFAULT 0,
            created_at INTEGER NOT NULL,
            updated_at INTEGER
        );
        """

        // 记忆缓存表
        let createMemoryTable = """
        CREATE TABLE IF NOT EXISTS memories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            memory_id TEXT UNIQUE NOT NULL,
            user_id TEXT NOT NULL,
            character_id TEXT NOT NULL,
            content TEXT NOT NULL,
            memory_type TEXT DEFAULT 'fact',
            source TEXT DEFAULT 'auto',
            importance INTEGER DEFAULT 3,
            created_at INTEGER NOT NULL,
            updated_at INTEGER
        );
        """

        executeSQL(createMessageTable)
        executeSQL(createSessionTable)
        executeSQL(createCharacterTable)
        executeSQL(createMemoryTable)
    }

    // MARK: - 执行 SQL
    private func executeSQL(_ sql: String) {
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK {
            if sqlite3_step(statement) != SQLITE_DONE {
                print("SQL 执行失败: \(sql)")
            }
        }
        sqlite3_finalize(statement)
    }

    // MARK: - 聊天消息操作

    func saveMessage(_ message: LocalMessage) {
        let sql = """
        INSERT OR REPLACE INTO messages (message_id, session_id, character_id, user_id, role, content, message_type, user_emotion, reply_emotion, voice_url, voice_duration, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """

        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, message.message_id, -1, nil)
            sqlite3_bind_text(statement, 2, message.session_id, -1, nil)
            sqlite3_bind_text(statement, 3, message.character_id, -1, nil)
            sqlite3_bind_text(statement, 4, message.user_id, -1, nil)
            sqlite3_bind_text(statement, 5, message.role, -1, nil)
            sqlite3_bind_text(statement, 6, message.content, -1, nil)
            sqlite3_bind_text(statement, 7, message.message_type, -1, nil)
            sqlite3_bind_text(statement, 8, message.user_emotion, -1, nil)
            sqlite3_bind_text(statement, 9, message.reply_emotion, -1, nil)
            sqlite3_bind_text(statement, 10, message.voice_url, -1, nil)
            if let duration = message.voice_duration {
                sqlite3_bind_double(statement, 11, duration)
            } else {
                sqlite3_bind_null(statement, 11)
            }
            sqlite3_bind_int64(statement, 12, message.created_at)
            sqlite3_bind_int64(statement, 13, message.updated_at ?? message.created_at)

            if sqlite3_step(statement) != SQLITE_DONE {
                print("保存消息失败")
            }
        }
        sqlite3_finalize(statement)
    }

    func getMessages(sessionId: String, limit: Int = 50, offset: Int = 0) -> [LocalMessage] {
        var messages: [LocalMessage] = []
        let sql = "SELECT * FROM messages WHERE session_id = ? ORDER BY created_at DESC LIMIT ? OFFSET ?;"

        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, sessionId, -1, nil)
            sqlite3_bind_int(statement, 2, Int32(limit))
            sqlite3_bind_int(statement, 3, Int32(offset))

            while sqlite3_step(statement) == SQLITE_ROW {
                let message = LocalMessage(
                    id: Int(sqlite3_column_int64(statement, 0)),
                    message_id: String(cString: sqlite3_column_text(statement, 1)),
                    session_id: String(cString: sqlite3_column_text(statement, 2)),
                    character_id: String(cString: sqlite3_column_text(statement, 3)),
                    user_id: String(cString: sqlite3_column_text(statement, 4)),
                    role: String(cString: sqlite3_column_text(statement, 5)),
                    content: String(cString: sqlite3_column_text(statement, 6)),
                    message_type: String(cString: sqlite3_column_text(statement, 7)),
                    user_emotion: sqlite3_column_text(statement, 8) != nil ? String(cString: sqlite3_column_text(statement, 8)) : nil,
                    reply_emotion: sqlite3_column_text(statement, 9) != nil ? String(cString: sqlite3_column_text(statement, 9)) : nil,
                    voice_url: sqlite3_column_text(statement, 10) != nil ? String(cString: sqlite3_column_text(statement, 10)) : nil,
                    voice_duration: sqlite3_column_type(statement, 11) != SQLITE_NULL ? sqlite3_column_double(statement, 11) : nil,
                    created_at: sqlite3_column_int64(statement, 12),
                    updated_at: sqlite3_column_type(statement, 13) != SQLITE_NULL ? sqlite3_column_int64(statement, 13) : nil
                )
                messages.append(message)
            }
        }
        sqlite3_finalize(statement)
        return messages.reversed()
    }

    // MARK: - 会话操作

    func saveSession(_ session: LocalSession) {
        let sql = """
        INSERT OR REPLACE INTO sessions (session_id, user_id, character_id, last_message, last_message_at, unread_count, is_pinned, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
        """

        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, session.session_id, -1, nil)
            sqlite3_bind_text(statement, 2, session.user_id, -1, nil)
            sqlite3_bind_text(statement, 3, session.character_id, -1, nil)
            sqlite3_bind_text(statement, 4, session.last_message, -1, nil)
            sqlite3_bind_int64(statement, 5, session.last_message_at)
            sqlite3_bind_int(statement, 6, Int32(session.unread_count))
            sqlite3_bind_int(statement, 7, session.is_pinned ? 1 : 0)
            sqlite3_bind_int64(statement, 8, session.created_at)
            sqlite3_bind_int64(statement, 9, session.updated_at ?? session.created_at)

            if sqlite3_step(statement) != SQLITE_DONE {
                print("保存会话失败")
            }
        }
        sqlite3_finalize(statement)
    }

    func getSessions(userId: String) -> [LocalSession] {
        var sessions: [LocalSession] = []
        let sql = "SELECT * FROM sessions WHERE user_id = ? ORDER BY is_pinned DESC, last_message_at DESC;"

        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_text(statement, 1, userId, -1, nil)

            while sqlite3_step(statement) == SQLITE_ROW {
                let session = LocalSession(
                    id: Int(sqlite3_column_int64(statement, 0)),
                    session_id: String(cString: sqlite3_column_text(statement, 1)),
                    user_id: String(cString: sqlite3_column_text(statement, 2)),
                    character_id: String(cString: sqlite3_column_text(statement, 3)),
                    last_message: sqlite3_column_text(statement, 4) != nil ? String(cString: sqlite3_column_text(statement, 4)) : nil,
                    last_message_at: sqlite3_column_int64(statement, 5),
                    unread_count: Int(sqlite3_column_int(statement, 6)),
                    is_pinned: sqlite3_column_int(statement, 7) == 1,
                    created_at: sqlite3_column_int64(statement, 8),
                    updated_at: sqlite3_column_type(statement, 9) != SQLITE_NULL ? sqlite3_column_int64(statement, 9) : nil
                )
                sessions.append(session)
            }
        }
        sqlite3_finalize(statement)
        return sessions
    }

    // MARK: - 清除数据
    func clearAllData() {
        executeSQL("DELETE FROM messages;")
        executeSQL("DELETE FROM sessions;")
        executeSQL("DELETE FROM characters;")
        executeSQL("DELETE FROM memories;")
    }

    func deleteSession(sessionId: String) {
        executeSQL("DELETE FROM messages WHERE session_id = '\(sessionId)';")
        executeSQL("DELETE FROM sessions WHERE session_id = '\(sessionId)';")
    }
}

// MARK: - 本地模型
struct LocalMessage {
    var id: Int?
    let message_id: String
    let session_id: String
    let character_id: String
    let user_id: String
    let role: String
    let content: String
    let message_type: String
    var user_emotion: String?
    var reply_emotion: String?
    var voice_url: String?
    var voice_duration: Double?
    let created_at: Int64
    var updated_at: Int64?
}

struct LocalSession {
    var id: Int?
    let session_id: String
    let user_id: String
    let character_id: String
    var last_message: String?
    var last_message_at: Int64
    var unread_count: Int
    var is_pinned: Bool
    let created_at: Int64
    var updated_at: Int64?
}
