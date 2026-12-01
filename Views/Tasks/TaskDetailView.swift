import SwiftUI

struct TaskDetailView: View {
    let task: TaskItem
    let team: Team
    @ObservedObject var viewModel: TaskViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var details: String
    @State private var assignee: String
    @State private var status: TaskStatus
    @State private var dueDate: Date
    @State private var isSaving = false

    // Initializes form fields from the selected task
    init(task: TaskItem, team: Team, viewModel: TaskViewModel) {
        self.task = task
        self.team = team
        self.viewModel = viewModel
        _title = State(initialValue: task.title)
        _details = State(initialValue: task.details)
        _assignee = State(initialValue: task.assignedTo)
        _status = State(initialValue: task.status)
        _dueDate = State(initialValue: task.dueDate)
    }

    // True when the task is not done and its due date has passed
    private var isOverdue: Bool {
        status != .done && dueDate < .now
    }

    var body: some View {
        NavigationStack {
            Form {
                if viewModel.isLeader {
                    leaderForm
                } else {
                    memberDetails
                }

                if let message = viewModel.errorMessage {
                    Text(message).foregroundStyle(.red)
                }
            }
            .navigationTitle(viewModel.isLeader ? "Edit Task" : "Task Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if viewModel.isLeader {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") { Task { await save() } }
                            .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || isSaving)
                    }
                } else {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
            }
            .onAppear { viewModel.errorMessage = nil }
        }
    }

    // Editable fields for the team leader
    @ViewBuilder
    private var leaderForm: some View {
        Section("Task") {
            TextField("Title", text: $title)
            TextField("Details", text: $details, axis: .vertical)
                .lineLimit(3...8)
        }
        Section("Status") {
            Picker("Status", selection: $status) {
                ForEach(TaskStatus.allCases, id: \.self) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.segmented)
        }
        Section("Assignment") {
            Picker("Assign to", selection: $assignee) {
                ForEach(team.memberNames.sorted { $0.value < $1.value }, id: \.key) { member in
                    Text("@\(member.value)").tag(member.key)
                }
            }
            DatePicker("Due", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
        }
    }

    // Read-only details + status switcher for regular team members
    @ViewBuilder
    private var memberDetails: some View {
        Section("Task") {
            Text(task.title)
                .font(.headline)
            if task.details.isEmpty {
                Text("No details provided.")
                    .foregroundStyle(.secondary)
            } else {
                Text(task.details)
            }
        }
        Section("Status") {
            Picker("Status", selection: $status) {
                ForEach(TaskStatus.allCases, id: \.self) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: status) { _, newStatus in
                Task { await viewModel.updateStatus(task, to: newStatus) }
            }
        }
        Section("Info") {
            LabeledContent("Assigned to", value: "@\(task.assignedToName)")
            LabeledContent("Due") {
                Text(task.dueDate.formatted(date: .abbreviated, time: .shortened))
                    .foregroundStyle(isOverdue ? Color.red : Color.secondary)
            }
            LabeledContent("Created", value: task.createdAt.formatted(date: .abbreviated, time: .omitted))
        }
    }

    // Saves leader edits and closes the sheet on success
    private func save() async {
        isSaving = true
        let name = team.memberNames[assignee] ?? task.assignedToName
        let saved = await viewModel.update(task, title: title, details: details,
                                           assignedTo: assignee, assignedToName: name,
                                           status: status, dueDate: dueDate)
        isSaving = false
        if saved { dismiss() }
    }
}
