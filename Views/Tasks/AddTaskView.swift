import SwiftUI

struct AddTaskView: View {
    let team: Team
    @ObservedObject var viewModel: TaskViewModel
    @EnvironmentObject private var auth: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var details = ""
    @State private var selectedAssignees: Set<String> = []
    @State private var dueDate = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
    @State private var isSaving = false

    // Team members sorted alphabetically by username
    private var sortedMembers: [(key: String, value: String)] {
        team.memberNames.sorted { $0.value < $1.value }
    }

    // True when every team member is currently selected
    private var allSelected: Bool {
        !sortedMembers.isEmpty && selectedAssignees.count == sortedMembers.count
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Task") {
                    TextField("Title", text: $title)
                    TextField("Details", text: $details, axis: .vertical)
                        .lineLimit(3...6)
                }
                Section {
                    ForEach(sortedMembers, id: \.key) { member in
                        let isSelected = selectedAssignees.contains(member.key)
                        Button {
                            if isSelected {
                                selectedAssignees.remove(member.key)
                            } else {
                                selectedAssignees.insert(member.key)
                            }
                        } label: {
                            HStack {
                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(isSelected ? Theme.pulse : .secondary)
                                Text("@\(member.value)")
                                    .foregroundStyle(.primary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    HStack {
                        Text("Assign to (\(selectedAssignees.count) selected)")
                        Spacer()
                        Button(allSelected ? "Clear" : "Select All") {
                            if allSelected {
                                selectedAssignees.removeAll()
                            } else {
                                selectedAssignees = Set(sortedMembers.map(\.key))
                            }
                        }
                        .font(.caption.bold())
                        .textCase(nil)
                    }
                }
                Section("Deadline") {
                    DatePicker("Due", selection: $dueDate, in: Date.now..., displayedComponents: [.date, .hourAndMinute])
                }
                if let message = viewModel.errorMessage {
                    Text(message).foregroundStyle(.red)
                }
            }
            .navigationTitle("New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty
                                  || selectedAssignees.isEmpty || isSaving)
                }
            }
            .onAppear {
                viewModel.errorMessage = nil
                if selectedAssignees.isEmpty {
                    selectedAssignees.insert(auth.currentUser?.id ?? team.leaderId)
                }
            }
        }
    }

    // Saves the task for every selected member in one batch and closes the sheet on success
    private func save() async {
        isSaving = true
        let assignees = sortedMembers
            .filter { selectedAssignees.contains($0.key) }
            .map { (uid: $0.key, name: $0.value) }
        let saved = await viewModel.add(title: title, details: details,
                                        assignees: assignees, dueDate: dueDate)
        isSaving = false
        if saved { dismiss() }
    }
}
