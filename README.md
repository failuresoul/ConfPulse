# ConfPulse – Research Team & Conference Tracker

> **Never miss a deadline as a team.**

<p align="center">
  <img src="screenshots/confpulse_banner.png" alt="ConfPulse App Showcase" width="100%"/>
</p>

ConfPulse is an iOS app for university research labs. It shows live countdowns to AI / ML / CV / NLP / Robotics conference deadlines and gives each lab team a shared space for **tasks** and **links** (papers, blogs, Overleaf projects), all synced in real time with Firebase.

Built with **SwiftUI + MVVM**, **async/await** and **Firebase** (Auth + Firestore). It has no other third-party libraries.

---

## Contents
1. [Features](#features)
2. [Screenshots](#screenshots)
3. [Tech stack](#tech-stack)
4. [Architecture](#architecture)
5. [Project structure](#project-structure)
6. [Firestore data model](#firestore-data-model)
7. [Security rules](#security-rules)
8. [Getting started](#getting-started)
9. [Conference feed](#conference-feed)
10. [Testing checklist](#testing-checklist)
11. [Design decisions](#design-decisions)
12. [Mobile Computing Laboratory Concepts Applied](#mobile-computing-laboratory-concepts-applied)

---

## Features

| Feature | What it does |
|---|---|
| **Accounts** | Sign up with email, password and a unique lowercase username. Sign in, stay signed in across restarts, log out. Shows friendly messages for wrong password, email in use, weak password and invalid email. |
| **Conferences** | Online JSON feed with an offline fallback. Each card shows a live countdown (`12d 04h 33m 09s`) and a coloured urgency bar (red < 7 days, orange < 30 days, green otherwise, grey = Closed). Search by name, filter by area, toggle "Hide closed", pull to refresh, open the website. |
| **Teams** | Create a team (you become the leader 👑). The team list updates live. Each team has a segmented view: **Tasks · Links · Members**. |
| **Members** | The leader searches users by username and adds them, with clear messages for "No user found", "That's you" and "Already in this team". The leader swipes to remove a member. Members can leave. |
| **Tasks** | The leader assigns a task to **one, multiple (3–4), or all members at once** using a multi-select checklist (committed atomically with a Firestore `WriteBatch`) and sees tasks grouped by member. Members see only **My Tasks**. Each row previews task `details`; tapping a row opens **Task Details / Edit** (leaders edit all fields, members view full details and change status). Tap the status chip to cycle *To Do → Doing → Done*, or swipe **Start** / **Done**. Overdue dates turn red. A **Team Pulse** ring shows the percentage done and pulses green at 100%. |
| **Links** | Any member shares a paper, blog, Overleaf or other link. `https://` is added automatically and invalid URLs are rejected. Tap a link to open it. The person who added it, or the leader, can delete it. |

---

## Screenshots

### Authentication & Conferences
| Log In | Create Account | Conferences (All) | Area Filter (CV) |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/15_login_screen.jpg" width="190" alt="Login Screen"/> | <img src="screenshots/05_signup_screen.jpg" width="190" alt="Sign Up Screen"/> | <img src="screenshots/02_conferences_all.jpg" width="190" alt="Conferences All"/> | <img src="screenshots/09_conferences_cv_filter.jpg" width="190" alt="Conferences CV Filter"/> |

### Teams, Members & Profile
| Teams List | Create Team | Team Members | Profile |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/07_teams_list.jpg" width="190" alt="Teams List"/> | <img src="screenshots/10_new_team_sheet.jpg" width="190" alt="Create Team"/> | <img src="screenshots/03_team_members.jpg" width="190" alt="Team Members"/> | <img src="screenshots/08_profile_screen.jpg" width="190" alt="Profile Screen"/> |

### Role-Based Tasks, Team Pulse & Research Links
| Leader View (40% Pulse) | Leader View (67% Pulse) | Member View (Doing) | Member View (100% Done) |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/04_tasks_leader_40pct.jpg" width="190" alt="Leader Tasks 40%"/> | <img src="screenshots/13_tasks_leader_67pct.jpg" width="190" alt="Leader Tasks 67%"/> | <img src="screenshots/14_member_tasks_0pct_doing.jpg" width="190" alt="Member Tasks Doing"/> | <img src="screenshots/12_member_tasks_100pct_done.jpg" width="190" alt="Member Tasks 100% Done"/> |

| Shared Team Links | Add New Link |
| :---: | :---: |
| <img src="screenshots/06_team_links.jpg" width="210" alt="Shared Team Links"/> | <img src="screenshots/01_new_link_sheet.jpg" width="210" alt="Add New Link"/> |

### Firebase Backend (Authentication & Cloud Firestore)
| Firebase Authentication | Cloud Firestore — Teams (`tasks` & `links`) | Cloud Firestore — Users |
| :---: | :---: | :---: |
| <img src="screenshots/18_firebase_auth_users.jpg" width="280" alt="Firebase Auth Users"/> | <img src="screenshots/16_firebase_firestore_teams.png" width="280" alt="Firestore Teams Collection"/> | <img src="screenshots/17_firebase_firestore_users.png" width="280" alt="Firestore Users Collection"/> |

---

## Tech stack

| | |
|---|---|
| Language / UI | Swift 5.9, SwiftUI |
| Minimum iOS | 17.0 |
| Xcode | 15.2 or later |
| Architecture | MVVM, one `@MainActor` ViewModel per feature, async/await |
| Backend | Firebase Authentication (Email/Password), Cloud Firestore |
| Packages | `firebase-ios-sdk` via Swift Package Manager: **FirebaseAuth** and **FirebaseFirestore** only |
| Conference data | JSON file hosted on GitHub (raw URL), with a copy bundled in the app |

---

## Architecture

### Overview

```mermaid
flowchart TB
    subgraph APP["ConfPulse app (SwiftUI)"]
        direction TB
        ENTRY["ConfPulseApp<br/>FirebaseApp.configure()"] --> CV["ContentView<br/>LoginView or MainTabView"]

        subgraph VIEWS["Views"]
            AUTHV["Auth<br/>LoginView · SignUpView"]
            CONFV["Conferences<br/>ConferenceListView · ConferenceRowView"]
            TEAMV["Teams<br/>TeamListView · TeamDetailView<br/>CreateTeamView · AddMemberView"]
            TASKV["Tasks<br/>TaskListView · TaskRowView<br/>AddTaskView · TaskDetailView"]
            LINKV["Links<br/>LinkListView · AddLinkView"]
            PROFV["Profile<br/>ProfileView"]
            RING["Components<br/>PulseRing"]
        end

        subgraph VMS["ViewModels (@MainActor, async/await)"]
            AVM["AuthViewModel"]
            CVM["ConferenceViewModel"]
            TVM["TeamViewModel"]
            TKVM["TaskViewModel"]
            LVM["LinkViewModel"]
        end

        subgraph MODELS["Models (Codable)"]
            M["AppUser · Team · TaskItem<br/>LinkItem · Conference"]
        end

        UTIL["Utilities<br/>AppConfig · Countdown · Theme"]

        CV --> VIEWS
        AUTHV & PROFV --> AVM
        CONFV --> CVM
        TEAMV --> TVM
        TASKV --> TKVM
        LINKV --> LVM
        TASKV --> RING
        VMS --> MODELS
        VIEWS -.-> UTIL
        VMS -.-> UTIL
    end

    subgraph CLOUD["Cloud"]
        FA[("Firebase Auth")]
        FS[("Cloud Firestore")]
        GH[("GitHub raw<br/>conferences.json")]
    end

    BUNDLE[("Bundled<br/>conferences.json")]

    AVM -->|"sign up / sign in"| FA
    AVM -->|"users/{uid}"| FS
    TVM -->|"live listener: teams"| FS
    TKVM -->|"live listener: tasks"| FS
    LVM -->|"live listener: links"| FS
    CVM -->|"URLSession"| GH
    CVM -.->|"offline fallback"| BUNDLE
```

### How the layers talk

- **Views** only draw the screen and forward user actions. They hold no Firebase code.
- **ViewModels** are `ObservableObject`s marked `@MainActor`. They talk to Firebase or the network with `async/await` and publish state (`@Published`) that the views redraw from.
- **Models** are plain `Codable` structs. Firestore turns documents into them with `data(as:)`.
- **Utilities** hold shared constants (`AppConfig`), pure helper functions (`Countdown`) and styling (`Theme`, `.cardStyle()`).

### Who owns which ViewModel

```mermaid
flowchart LR
    APPV["ConfPulseApp"] -->|"@StateObject<br/>environmentObject"| A["AuthViewModel"]
    TAB["MainTabView"] -->|"@StateObject<br/>environmentObject"| T["TeamViewModel"]
    CL["ConferenceListView"] -->|"@StateObject"| C["ConferenceViewModel"]
    TL["TaskListView"] -->|"@StateObject<br/>init(teamId, myUid, isLeader)"| K["TaskViewModel"]
    LL["LinkListView"] -->|"@StateObject<br/>init(teamId)"| L["LinkViewModel"]
```

- **AuthViewModel** lives for the whole app, so every screen knows who is signed in.
- **TeamViewModel** lives in `MainTabView`. It starts its Firestore listener when the profile loads and stops on log out. The team screens stay live while you navigate.
- **TaskViewModel** and **LinkViewModel** are created per team and listen only while their segment is on screen.

### Sign-up flow

```mermaid
sequenceDiagram
    actor U as User
    participant V as SignUpView
    participant VM as AuthViewModel
    participant A as Firebase Auth
    participant F as Firestore

    U->>V: username, email, password
    V->>VM: signUp(email, password, username)
    VM->>VM: trim + lowercase, check ^[a-z0-9_]{3,20}$
    VM->>A: createUser (FIRST – rules only let signed-in users read users)
    A-->>VM: uid
    VM->>F: users where username == name, limit 1
    alt username taken
        VM->>A: delete the new account
        VM-->>V: "Username already taken"
    else free
        VM->>F: setData users/{uid}
        VM-->>V: isLoggedIn = true → MainTabView
    end
```

### Real-time sync (Multi-Member Batch Assign & Task Edit)

```mermaid
sequenceDiagram
    participant L as Leader's phone
    participant F as Firestore
    participant M1 as Member 1's phone
    participant M2 as Member 2's phone

    L->>F: WriteBatch commit (assign 1 task to multiple members)
    F-->>L: snapshot listener → grouped list updates
    F-->>M1: snapshot listener (assignedTo == uid1) → "My Tasks" updates
    F-->>M2: snapshot listener (assignedTo == uid2) → "My Tasks" updates
    L->>F: updateData via TaskDetailView (edit title / details / dueDate)
    F-->>M1: live details update
    M1->>F: updateData status = "done"
    F-->>L: Team Pulse ring recalculates live
    F-->>M1: Member ring reaches 100% and pulses green
```

### App navigation & user flow

```mermaid
flowchart TD
    START(["App Launch<br/>ConfPulseApp"]) --> CFG["FirebaseApp.configure()<br/>+ Keychain Session Check"]
    CFG --> AUTH{"Logged In?"}

    AUTH -->|"No"| LOGIN["LoginView"]
    LOGIN -->|"Create Account"| SIGNUP["SignUpView"]
    LOGIN -->|"Log In"| TAB["MainTabView"]
    SIGNUP -->|"Sign Up + Rollback Check"| TAB
    AUTH -->|"Yes"| TAB

    TAB --> CONF["Conferences Tab<br/>Search · Area Filter · Hide Closed"]
    CONF -->|"Online"| GH["GitHub Raw JSON"]
    CONF -.->|"Offline Fallback"| BUNDLE["Bundled conferences.json"]
    CONF -->|"Tap Website"| SAFARI1["Safari"]

    TAB --> TEAMS["Teams Tab<br/>TeamListView"]
    TEAMS -->|"+ Button"| CREATE["CreateTeamView<br/>(Become Leader)"]
    TEAMS -->|"Tap Team"| DETAIL["TeamDetailView<br/>(Tasks · Links · Members)"]

    DETAIL -->|"Tasks"| TASKS["TaskListView + PulseRing"]
    TASKS -->|"+ Leader"| ADDTASK["AddTaskView<br/>(Multi-Select + WriteBatch)"]
    TASKS -->|"Tap Row"| EDIT["TaskDetailView<br/>(Leader: Edit · Member: Details & Status)"]

    DETAIL -->|"Links"| LINKS["LinkListView"]
    LINKS -->|"+ Any Member"| ADDLINK["AddLinkView<br/>(Auto https:// Check)"]
    LINKS -->|"Tap Link"| SAFARI2["Safari"]

    DETAIL -->|"Members"| MEM["Members List<br/>(Remove / Leave Team)"]
    MEM -->|"Leader"| ADDMEM["AddMemberView<br/>(Exact Username Search)"]

    TAB --> PROF["Profile Tab<br/>ProfileView"]
    PROF -->|"Log Out"| LOGIN
```

---

## Project structure

```
ConfPulse/
├── ConfPulse.xcodeproj/            Ready-to-open Xcode project (SPM + shared scheme)
├── ConfPulse.entitlements          Keychain Sharing entitlement for Firebase Auth
├── ConfPulseApp.swift              App entry: FirebaseApp.configure(), shares AuthViewModel
├── ContentView.swift               Root: LoginView or MainTabView
├── GoogleService-Info.plist        Firebase config (keep private in public repos)
├── Models/
│   ├── AppUser.swift               users/{uid}
│   ├── Team.swift                  teams/{teamId}
│   ├── TaskItem.swift              tasks + TaskStatus (todo/doing/done, title, color, cycled)
│   ├── LinkItem.swift              links + LinkType (paper/blog/overleaf/other, SF Symbol)
│   └── Conference.swift            one entry of conferences.json
├── ViewModels/
│   ├── AuthViewModel.swift         sign up (with rollback) / in / out, profile, friendly errors
│   ├── ConferenceViewModel.swift   download feed, offline fallback, search & filters
│   ├── TeamViewModel.swift         live teams, create, search/add/remove members
│   ├── TaskViewModel.swift         live tasks (leader: all, member: own), batch add, edit, status, progress
│   └── LinkViewModel.swift         live links, add with URL check, delete
├── Views/
│   ├── MainTabView.swift           Conferences · Teams · Profile tabs
│   ├── Auth/                       LoginView, SignUpView
│   ├── Conferences/                ConferenceListView, ConferenceRowView
│   ├── Teams/                      TeamListView, CreateTeamView, TeamDetailView, AddMemberView
│   ├── Tasks/                      TaskListView, TaskRowView, AddTaskView, TaskDetailView
│   ├── Links/                      LinkListView, AddLinkView
│   ├── Profile/                    ProfileView
│   └── Components/                 PulseRing (Team Pulse progress ring)
├── Utilities/
│   ├── AppConfig.swift             collection names, feed URL, urgency limits
│   ├── Countdown.swift             text(until:now:) and color(until:now:)
│   └── Theme.swift                 coral "pulse" accent and .cardStyle()
├── Resources/
│   └── conferences.json            offline copy of the conference feed
├── Assets.xcassets/                AppIcon (1024×1024), AppLogo (512×512), AccentColor
└── Preview Content/                Xcode SwiftUI Preview assets
```

Each file holds one main type with the same name, and every function has a one-line comment above it.

---

## Firestore data model

```mermaid
erDiagram
    USERS {
        string id "Firebase uid (also the doc ID)"
        string username "lowercase, unique"
        string email
        timestamp createdAt
    }
    TEAMS {
        string name
        string leaderId "uid"
        array memberIds "uid list"
        map memberNames "uid → username"
        timestamp createdAt
    }
    TASKS {
        string title
        string details
        string assignedTo "uid"
        string assignedToName
        string status "todo | doing | done"
        timestamp dueDate
        timestamp createdAt
    }
    LINKS {
        string title
        string url
        string type "paper | blog | overleaf | other"
        string addedBy "uid"
        string addedByName
        timestamp createdAt
    }
    USERS }o--o{ TEAMS : "member of (memberIds)"
    TEAMS ||--o{ TASKS : "teams/{teamId}/tasks"
    TEAMS ||--o{ LINKS : "teams/{teamId}/links"
    USERS ||--o{ TASKS : "assignedTo"
```

| Path | Fields |
|---|---|
| `users/{uid}` | `id`, `username`, `email`, `createdAt` |
| `teams/{teamId}` | `name`, `leaderId`, `memberIds [uid]`, `memberNames {uid: username}`, `createdAt` |
| `teams/{teamId}/tasks/{taskId}` | `title`, `details`, `assignedTo`, `assignedToName`, `status`, `dueDate`, `createdAt` |
| `teams/{teamId}/links/{linkId}` | `title`, `url`, `type`, `addedBy`, `addedByName`, `createdAt` |

**No composite indexes needed.** Every query uses at most one `whereField`, and sorting happens in Swift:

| Query | Used for |
|---|---|
| `users` where `username == x` (limit 1) | unique username check, member search |
| `teams` where `memberIds` array-contains `uid` | my teams |
| `teams/{id}/tasks` (all) | leader's task list |
| `teams/{id}/tasks` where `assignedTo == uid` | member's "My Tasks" |
| `teams/{id}/links` (all) | team links |

---

## Security rules

Paste these into **Firebase console → Firestore → Rules → Publish**.

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    function signedIn() {
      return request.auth != null;
    }

    function isMember(teamId) {
      return signedIn() &&
        request.auth.uid in get(/databases/$(database)/documents/teams/$(teamId)).data.memberIds;
    }

    match /users/{uid} {
      allow read: if signedIn();
      allow create, update: if signedIn() && request.auth.uid == uid;
    }

    match /teams/{teamId} {
      allow read: if signedIn() && request.auth.uid in resource.data.memberIds;

      allow create: if signedIn()
        && request.resource.data.leaderId == request.auth.uid
        && request.resource.data.memberIds == [request.auth.uid];

      allow update: if signedIn() && (
        request.auth.uid == resource.data.leaderId
        || (request.auth.uid in resource.data.memberIds
            && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['memberIds', 'memberNames'])
            && request.resource.data.memberIds == resource.data.memberIds.removeAll([request.auth.uid]))
      );

      match /tasks/{taskId} {
        allow read, write: if isMember(teamId);
      }
      match /links/{linkId} {
        allow read, write: if isMember(teamId);
      }
    }
  }
}
```

| Rule | Why |
|---|---|
| Any signed-in user can read `users` | Needed for the unique-username check and member search. |
| You can only write your own `users/{uid}` | Nobody can change someone else's profile. |
| Only members can read a team | Teams are private to their members. |
| Only the leader can update a team | Only the leader adds or removes members and renames the team. The one exception: a member may remove **only themselves** ("Leave team"). |
| Members can read and write tasks and links | Everyone in the team works on them. Who may delete is enforced in the UI: tasks by the leader, links by the person who added them or the leader. |

---

## Getting started

### Requirements
- A Mac with **Xcode 15.2+**
- A Google account for Firebase

### 1. Firebase
1. Go to [console.firebase.google.com](https://console.firebase.google.com), **Create a project**. Analytics is not needed.
2. Click **Add app ▸ iOS** and use the bundle ID `com.confpulselab.ConfPulse`.
3. Download **GoogleService-Info.plist**.
4. Go to **Authentication ▸ Sign-in method ▸ Email/Password ▸ Enable**.
5. Go to **Firestore Database ▸ Create database**. Use the database ID `(default)` and start in test mode, then publish the [security rules](#security-rules).

### 2. Xcode
`ConfPulse.xcodeproj` is already included and pre-configured (iOS 17.0+, Bundle ID `com.confpulselab.ConfPulse`, Swift Package Manager dependency on `firebase-ios-sdk` for **FirebaseAuth** and **FirebaseFirestore**, and all source/resource build phases).

1. Double-click **`ConfPulse.xcodeproj`** to open it in Xcode.
2. Wait a moment for Xcode to automatically resolve and download the `firebase-ios-sdk` package (check the progress bar at the top of Xcode).
3. If you are using your own Firebase project, replace `GoogleService-Info.plist` with the one downloaded in step 1.
4. Choose an iOS 17+ Simulator (e.g. **iPhone 15** or **iPhone 16**) in the top toolbar and press **⌘R**.
   - To run on a physical iPhone instead, select the **ConfPulse** target ▸ **Signing & Capabilities** and pick your Apple ID under **Team**.

---

## Conference feed

The conference list is downloaded from a public GitHub file, so it can be updated without shipping a new app version.

1. Create a **public** repo named `confpulse-data` and upload `Resources/conferences.json`.
2. Open the file, click **Raw**, and copy the URL.
3. Put the URL in `Utilities/AppConfig.swift` → `conferenceFeedURL`.

Feed format:

```json
[
  {
    "name": "CVPR",
    "fullName": "IEEE/CVF Conference on Computer Vision and Pattern Recognition",
    "area": "CV",
    "deadline": "2026-11-21T23:59:59-12:00",
    "location": "TBA",
    "website": "https://cvpr.thecvf.com"
  }
]
```

- **`area`:** one of `ML`, `CV`, `NLP`, `Robotics`, `Systems`.
- **`deadline`:** ISO 8601 with a timezone. AoE (Anywhere on Earth) deadlines use `-12:00`.
- **Offline fallback:** if the download fails, the app loads the bundled copy and shows *"Offline – showing saved list"*.

> ⚠️ The dates in `conferences.json` are **samples**. Check them on each conference's official website.

---

## Testing checklist

Use two accounts: **alice** (leader) and **bob** (member). Two simulators make the live updates easy to see.

**Auth**
- [ ] Sign up as alice → `users/{uid}` appears with a lowercase username
- [ ] Reusing the username `alice` → "Username already taken" (no extra Auth user created)
- [ ] Wrong password / weak password / invalid email → friendly messages
- [ ] Restart the app → still signed in; **Log out** → login screen

**Conferences**
- [ ] Countdown ticks every second; bar colours red / orange / green / grey "Closed"
- [ ] Area picker, search, **Hide closed**, **Website**, pull to refresh
- [ ] Wi-Fi off → "Offline – showing saved list"

**Teams & members**
- [ ] alice creates a team → 👑 and "1 member"; bob sees "No teams yet"
- [ ] Search `nobody` / `alice` / `bob` → "No user found" / "That's you" / result card → **Add**
- [ ] Team appears on bob's phone live; only alice sees **Add member**
- [ ] alice swipes to remove bob; her own row has no swipe; bob can **Leave team**

**Tasks**
- [ ] alice assigns one task to multiple members (or **Select All**) in one tap → created atomically via `WriteBatch`
- [ ] alice's tasks are grouped by member; bob sees only "My Tasks" with no **+** or delete
- [ ] Task row previews `details`; tapping a row opens **Task Details / Edit** (alice edits fields, bob views details & updates status)
- [ ] Chip tap cycles To Do → Doing → Done; **Start** / **Done** swipes
- [ ] Overdue (not done) dates are red; the Team Pulse ring updates live and pulses green at 100%

**Links**
- [ ] `arxiv.org/abs/1706.03762` → saved with `https://`, shows 📄 and `arxiv.org`
- [ ] `not a url` is rejected; tapping a link opens Safari
- [ ] bob can delete only his own links; alice can delete any link

**Security rules**
- [ ] Everything above still works after publishing the rules
- [ ] Rules Playground: unauthenticated read of `teams/{id}` → denied; bob renaming the team → denied

---

## Design decisions

- **`TaskItem`, not `Task`.** This avoids a clash with Swift concurrency's `Task`.
- **The Auth account is created before the username check.** The security rules only allow signed-in users to read `users`. If the name turns out to be taken, the new account is deleted again.
- **Snapshot listeners instead of manual refreshes.** Teams, tasks and links update on every phone within a second, with no reload code.
- **One `whereField` per query, sorted in Swift.** No composite indexes to create or maintain.
- **`memberNames` map on the team.** Showing member names needs no extra `users` reads. Adding uses the key `memberNames.<uid>`, and removing uses `FieldValue.delete()`.
- **Pure `Countdown` functions.** `text(until:now:)` and `color(until:now:)` take the current time as a parameter, so they are easy to test and to change.
- **`GoogleService-Info.plist`.** Keep it out of public repositories. Data is protected by the security rules, not by hiding the file.

---

## Mobile Computing Laboratory Concepts Applied

| Concept | Purpose |
|---|---|
| `@State` | Managing form fields, search text, sheet toggles, and selected members |
| `@Binding` | Connecting SwiftUI form controls, pickers, and toggles to state values |
| `ObservableObject` | Managing application data through ViewModels |
| `@Published` | Updating conference, team, task, and link lists in real time |
| `@StateObject` | Creating and maintaining ViewModels across view updates |
| `@ObservedObject` | Sharing ViewModels with child views and modal sheets |
| `@EnvironmentObject` | Sharing authenticated user and team information across screens |
| `MVVM` | Separating Models, Views, and ViewModels |
| `View Lifecycle` | Starting and stopping Firestore listeners during navigation |
| `Codable` | Converting application data models to and from JSON and Firestore |
| `JSONDecoder and Decodable` | Decoding conference JSON data into Swift objects |
| `API Response Handling` | Handling online conference feed responses and offline fallback |

---

## Author & Course

- **Student:** Nurul Absar Shadik (Roll: `2207065`, Section: B)
- **Course:** CSE 3218 — Mobile Computing Laboratory
- **Department:** Computer Science and Engineering, Khulna University of Engineering & Technology (KUET)
- **Instructors:** Md. Repon Islam (Assistant Professor) & Most. Kaniz Fatema Isha (Lecturer)

*SwiftUI · MVVM · Firebase.*
