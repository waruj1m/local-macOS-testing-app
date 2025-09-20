import Foundation
import EventKit
import Combine

/// Provides access and management of Reminders via EventKit on macOS.
@MainActor
class RemindersService: ObservableObject {
    private let store = EKEventStore()
    @Published var reminders: [EKReminder] = []
    @Published var accessGranted = false
    @Published var error: String?

    init() {
        requestAccess()
    }

    func requestAccess() {
        // Check current authorization status first
        let status = EKEventStore.authorizationStatus(for: .reminder)
        print("Current EventKit authorization status: \(status.rawValue)")
        
        switch status {
        case .notDetermined:
            // Use the modern API for macOS 26.0
            store.requestFullAccessToReminders { granted, err in
                Task { @MainActor in
                    print("EventKit permission response - granted: \(granted), error: \(String(describing: err))")
                    self.accessGranted = granted
                    if let err = err {
                        self.error = "Permission error: \(err.localizedDescription)"
                        print("EventKit error details: \(err)")
                    } else {
                        self.error = nil
                    }
                    if granted {
                        self.fetchReminders()
                    }
                }
            }
        case .denied, .restricted:
            Task { @MainActor in
                self.accessGranted = false
                self.error = "Reminders access denied. Please enable in System Preferences > Privacy & Security > Reminders"
            }
        case .authorized, .fullAccess:
            Task { @MainActor in
                self.accessGranted = true
                self.error = nil
                self.fetchReminders()
            }
        case .writeOnly:
            Task { @MainActor in
                self.accessGranted = false
                self.error = "Only write access available. Full access needed for this app."
            }
        @unknown default:
            Task { @MainActor in
                self.accessGranted = false
                self.error = "Unknown permission status"
            }
        }
    }
    
    func fetchReminders() {
        let predicate = store.predicateForReminders(in: nil)
        store.fetchReminders(matching: predicate) { reminders in
            Task { @MainActor in
                if let reminders = reminders {
                    self.reminders = reminders
                    self.error = nil
                } else {
                    self.reminders = []
                    self.error = "Failed to fetch reminders."
                }
            }
        }
    }

    func addReminder(title: String, notes: String? = nil, due: Date? = nil) {
        let reminder = EKReminder(eventStore: store)
        reminder.title = title
        reminder.notes = notes
        if let due = due {
            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: due)
            reminder.dueDateComponents = components
        }
        reminder.calendar = store.defaultCalendarForNewReminders()
        do {
            try store.save(reminder, commit: true)
            fetchReminders()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func updateReminder(_ reminder: EKReminder, title: String? = nil, notes: String? = nil, due: Date? = nil, completed: Bool? = nil) {
        if let title = title { reminder.title = title }
        if let notes = notes { reminder.notes = notes }
        if let due = due {
            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: due)
            reminder.dueDateComponents = components
        }
        if let completed = completed { reminder.isCompleted = completed }
        do {
            try store.save(reminder, commit: true)
            fetchReminders()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func completeReminder(_ reminder: EKReminder) {
        reminder.isCompleted = true
        do {
            try store.save(reminder, commit: true)
            fetchReminders()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func deleteReminder(_ reminder: EKReminder) {
        do {
            try store.remove(reminder, commit: true)
            fetchReminders()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
