import CoreData

/// 应用 Core Data 持久化栈单例。
///
/// 提供主队列 `viewContext` 与 `NSPersistentContainer`，并负责加载持久化存储。
final class CoreDataStack {
    /// 共享实例。
    static let shared = CoreDataStack()

    private init() {}

    /// 应用的持久化容器。
    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "ShengwenNotesModel")
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Core Data 加载失败: \(error), \(error.userInfo)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        return container
    }()

    /// 主队列托管对象上下文。
    var viewContext: NSManagedObjectContext {
        persistentContainer.viewContext
    }

    /// 保存当前上下文的变更。
    ///
    /// - Throws: 保存过程中产生的 `NSError` 或 Core Data 错误。
    func saveContext() throws {
        let context = viewContext
        if context.hasChanges {
            try context.save()
        }
    }
}
