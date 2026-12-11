# Quizzie Frontend Architecture

> Flutter Android client architecture based on `Quizzie Architecture v5.md` and the backend controllers, DTOs, hubs, and models currently present in this repository. AI question generation is excluded. Where the v5 plan and checked-in code differ, this document labels the checked-in route and calls out the gap instead of silently choosing a made-up contract.

## 1. Scope and principles

- Flutter Android application using Riverpod for dependency injection and state, Dio for REST, `signalr_netcore` for hubs, and Brick for local persistence/cache of backend models.
- Providers own controller instances. Each controller/provider groups endpoints for a backend area; each endpoint is a method on that controller. Presentation widgets call Riverpod notifiers, never Dio or Brick directly.
- Persist server-returned entities in Brick after successful reads and mutations. Hub events that carry entity data upsert that data; event-only notifications trigger an appropriate refresh. Local-only attachment download state is stored separately and never sent to the API.
- Keep REST DTOs, persisted models, and UI view models distinct. Parse backend JSON explicitly; enum values from the backend are strings in DTOs and should be parsed with tolerant converters.
- Paginated list endpoints use `fetched` offset and the backend batch size of 30. Append only when the requested offset follows the loaded count; upsert by id to avoid duplicates.
- Authenticated API calls use `Authorization: Bearer <access token>`. Azure SAS upload/download calls use a separate Dio client with no API auth interceptor.
- SignalR access tokens are passed with `accessTokenFactory`; the .NET SignalR client sends the token in the `access_token` query parameter for WebSockets/SSE because hubs cannot rely on authorization headers. Do not manually persist or log the query token.

## 2. App layers and provider graph

```text
Screens / Widgets
  └─ Riverpod feature Notifiers (UI state, commands, pagination, loading/error)
       ├─ Feature Controllers (endpoint methods; parse DTOs; coordinate local persistence)
       │    ├─ ApiClient (Dio + auth/refresh/error interceptors)
       │    ├─ Brick repositories (server models, offline cache)
       │    ├─ AttachmentStore (device-only file + attachment-state table)
       │    └─ Hub controllers (SignalR lifecycle and event streams)
       └─ Providers expose cached/remote state to widgets
```

Recommended provider families: `authControllerProvider`, `userControllerProvider`, `classroomControllerProvider`, `joinRequestControllerProvider`, `memberActionControllerProvider`, `announcementControllerProvider`, `attachmentControllerProvider`, `questionControllerProvider`, `practiceControllerProvider`, `quizControllerProvider`, `quizResultsControllerProvider`, `integrityControllerProvider`, `analyticsControllerProvider`, `classroomHubControllerProvider(classroomId)`, and `quizHubControllerProvider(quizId)`.

Controller naming is a frontend organization choice, not a claim that every backend controller has that exact name. Controllers are Riverpod-provided objects; their state is exposed through `AsyncNotifier`/`Notifier` providers (or generated equivalents). Keep each HTTP call in a named controller method with typed input and return model/DTO.

## 3. API conventions and response handling

- Base URL comes from build configuration (`API_BASE_URL`); do not hardcode environment addresses.
- JSON property names currently follow the C# DTO property names, serialized using ASP.NET Core defaults (camelCase JSON). Treat IDs as strings and timestamps as ISO-8601 values.
- Success may be `200` with a JSON body or `204` with no body (`ServiceResult`); methods with no entity return `void`/`Unit`, not a fabricated response model.
- Errors commonly return `{ "error": "message" }`; structured validation error data may also appear under `error`. Map 401 to refresh/re-auth flow, 403 to permission UI, 404 to missing/removed state, 409 to a conflict message, and 415 to unsupported attachment format. Do not assume all errors have the same concrete JSON type.
- Refresh uses both current token and refresh token. On refresh failure clear credentials, disconnect hubs, and return to sign-in. Logout revokes the refresh token, clears local user-scoped cache and attachment files/rows, then disconnects hubs.
- Never cache SAS URLs or access/refresh tokens in Brick entity tables.

## 4. Endpoint controllers

`Body`/`Query` below documents the request contract visible in checked-in DTOs/controllers. Responses are the DTO type where known; actions returning `204` are noted. `fetched` begins at 0 and advances by 30.

### 4.1 AuthController

Methods: `register(RegisterRequest) -> AuthResult`, `login(LoginRequest) -> AuthResult`, `refresh(RefreshRequest) -> AuthResult`, `logout(refreshToken) -> void`.

| Method | Endpoint                      | Input                                | Returns                                                                                                                                  |
| ------ | ----------------------------- | ------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------- |
| POST   | `/Auth/signup`                | `{userName,email,password,userRole}` | Auth result/token pair per `IAuth.SignUp`; inspect service response shape before final API integration (not pinned by DTO shown in repo) |
| POST   | `/Auth/login`                 | `{email,password}`                   | `{token,refreshToken,expiresIn}`                                                                                                         |
| POST   | `/Auth/refresh-token`         | `{token,refreshToken}`               | `{token,refreshToken,expiresIn}`                                                                                                         |
| POST   | `/Auth/logout/{refreshToken}` | Bearer access token; token in route  | 204                                                                                                                                      |

### 4.2 UserController

Methods: `getMe() -> UserProfile`, `changeUsername(newUsername) -> UserProfile`, `changePassword(currentPassword,newPassword) -> void`, `requestPfpUpload(contentType,sizeBytes) -> UploadUrl`, `setPfp(blobPath) -> UserProfile`, `deletePfp() -> void`.

Routes are `/User` GET, `/User/username` PATCH `{newUsername}`, `/User/password` PATCH `{currentPassword,newPassword}`, `/User/pfp/upload-url` POST `{contentType,sizeBytes}`, `/User/pfp` PUT `{blobPath}` and DELETE. Upload bytes to returned `uploadUrl` with `x-ms-blob-type: BlockBlob` and content type using unauthenticated blob Dio. Confirm only after PUT succeeds.

### 4.3 ClassroomController

Methods: `createClassroom(name)`, `listMyClassrooms()`, `getClassroom(classroomId)`, `getByJoinCode(joinCode)`, `listMembers(classroomId)`, `deleteClassroom(classroomId)`, `leaveClassroom(classroomId)`, `updateClassroom(classroomId,name,imageBlobPath)`, `requestClassroomImageUpload(classroomId,contentType,sizeBytes)`, and member action methods `ban/unban/promote/demote/kick(classroomId,memberId)`.

| Method | Endpoint | Input | Returns |
|---|---|---|---|
| POST | `/classrooms` | `{name}` | `ClassroomSummary` |
| GET | `/classrooms` | none | `List<ClassroomSummary>` |
| GET | `/classrooms/{classroomId}` | path | `ClassroomSummary` |
| GET | `/classrooms/get-classrooms/{joinCode}` | path | `ClassroomSummary` |
| GET | `/classrooms/{classroomId}/members` | path | `List<ClassroomMember>` |
| POST | `/classrooms/{classroomId}/join-requests` | path; bodyless | join request after resolving a join code to a classroom summary |
| PUT | `/classrooms/{classroomId}/update` | `{name,imageBlobPath}` | `ClassroomSummary` |
| POST | `/classrooms/{classroomId}/image/get-url` | `{contentType,sizeBytes}` | `UploadUrl` |
| POST | `/classrooms/{classroomId}/leave` | path; bodyless | 204 (route/service exists in v5/interface; not currently exposed in checked-in controller) |
| DELETE | `/classrooms/{classroomId}` | path | 204 (route/service exists in v5/interface; not currently exposed in checked-in controller) |
| POST | `/classrooms/{classroomId}/{memberId}/{ban\|unban\|promote\|demote\|kick}` | bodyless | 204 |

The classroom join flow resolves a six-character join code with `GET /classrooms/get-classrooms/{joinCode}`, previews the returned summary, then posts a request to `/classrooms/{classroomId}/join-requests`. The sample join code in §6 is six characters; confirm the exact code format with the backend.

The v5 route table describes image URL and update as `/classrooms/{id}/image/upload-url` and `PUT /classrooms/{id}`; current controller instead exposes `/image/get-url` and `/update`. Use checked-in routes until backend is changed; settle this before release.

### 4.4 JoinRequestController (classroom routes)

Methods: `create(classroomId)`, `listPending(classroomId)`, `approve(classroomId,requestId)`, `reject(classroomId,requestId)`, `clear(classroomId)`.

| Endpoint | Input | Returns |
|---|---|---|
| `POST /classrooms/{classroomId}/join-requests` | bodyless | result (often 204) |
| `GET /classrooms/{classroomId}/join-requests` | none | `List<JoinRequest>` |
| `POST /classrooms/{classroomId}/join-requests/{requestId}/approve` | bodyless | 204 |
| `POST /classrooms/{classroomId}/join-requests/{requestId}/reject` | bodyless | 204 |
| `DELETE /classrooms/{classroomId}/join-requests/clear` | bodyless | 204 |

### 4.5 AnnouncementController

Methods: `create(classroomId,content,hasAttachments) -> Announcement`, `list(classroomId,fetched) -> List<Announcement>`, `setPinned(classroomId,id,pinned) -> void`, `setReaction(classroomId,id,emoji) -> ReactionSummary`, `requestAttachmentUploads(...)`, `completeAttachments(...)`.

Routes: `POST /classrooms/{id}/announcements` body `{content,hasAttachments}`; `GET .../announcements?fetched=N`; `PUT .../announcements/pin` body `{pinned,id}`; `PUT .../announcements/reaction` body `{emoji,id}`. Upload route is `POST .../announcements/{announcementId}/attachments/upload-urls` with `{files:[{fileName,sizeBytes}]}` and returns `List<UploadSlot>`; notably checked-in `UploadFileRequest` has no `contentType`, while v5 designed declaration includes it. Complete route is `POST .../announcements/{announcementId}/attachments/complete` body `{files:[{fileName,blobPath}]}` and returns updated `Announcement`. v5 planned a register route and richer metadata DTO; implementation has `complete` and `AttachmentDto(id,kind,fileName,contentType,sizeBytes,url)`. Reconcile this before implementing file upload UI.

### 4.6 AttachmentController

No standalone attachment controller exists in current code. Attachment routes currently live under `AnnouncementController`. The v5 designed download/list/delete endpoints are not present in the checked-in controller. Do not call those until backend implements them. See §7 for required clarification.

### 4.7 QuestionController

Methods: `createQuestion`, `listQuestions(fetched)`, `updateQuestion`, `deactivateQuestion`, `reactivateQuestion`, `listTopics`, `createTopic`, `renameTopic`, `deleteTopic`.

Routes under `/classrooms/{classroomId}/questions`: POST body `{text,options,correctIndex,topicId?}` -> `Question`; GET `?fetched=N` -> `List<Question>`; PUT `/{id}` same body -> `Question`; DELETE `/{id}` -> 204; POST `/{id}` reactivates -> 204. Topics: GET/POST `/topics`, PUT `/topics/{id}`, DELETE `/topics/{id}`. Topic body `{name}`, response `Topic(id,name,activeQuestionCount)`. Checked-in topic GET is marked AllowAnonymous, despite the general v5 authenticated-by-default convention.

### 4.8 PracticeController

`getPractice(classroomId,count,topicIds) -> PracticeSet` at `GET /classrooms/{classroomId}/questions/practice`. DTOs define `{count,topicIds}` and a practice set `{salt,questions:[{id,text,options,correctIndex,topicId,topicName}],answerKey:[{questionId,hash}]}`. Current action binds request from GET body; GET bodies are inconsistently supported by clients/proxies. Confirm or change backend to query parameters/POST before Flutter call. Cache question set only if product wants repeat/offline set retention; grade locally from the provided answer key design.

### 4.9 QuizController and MiniQuizController

Methods cover create/list/get/update/draw/saveQuestions/start/end/join/submitAnswer, plus `setMiniQuestions`. Quiz REST answers are the only supported answer submission path.

| Action | Standard route | Mini route | Input / output |
|---|---|---|---|
| Create | `POST /classrooms/{id}/quizzes` | `POST /classrooms/{id}/mini-quizzes` | Standard `{title,timeLimitSeconds,scheduledAt}` -> `Quiz`; Mini v5 design adds `{title,topicIds,count,scheduledAt?}`, but checked-in shares `CreateQuizRequest`; verify actual service requirements |
| List | `GET .../quizzes?fetched=N` | no list action in checked-in mini controller | `List<Quiz>`; v5 describes separate mini list route, currently missing |
| Get | `GET .../quizzes/{quizId}` | `GET .../mini-quizzes/{quizId}` | `QuizDetail(quiz,questions)` |
| Update | `PUT .../{quizId}` | same under mini route | `{title,timeLimitSeconds,scheduledAt}` -> `Quiz` |
| Draw | `POST .../{quizId}/draw` | `POST .../{quizId}/set-questions` | `{topicIds,count?}`; Standard returns `List<DrawnQuestion>`, mini returns void |
| Save question selection | `PUT .../{quizId}/questions` | not exposed (mini set-questions is one action) | `{questionIds}` -> `QuizDetail` |
| Start / End | `POST .../{quizId}/start` and `/end` | same | bodyless -> 204 |
| Join | `POST .../{quizId}/join` | same | bodyless -> `Quiz` in service DTO or 204 depending result |
| Answer | `POST .../{quizId}/answers` | same | `{quizQuestionId,selectedIndex}` -> 204 |
| My result | `GET .../{quizId}/results/me` | same | `MyResult` |
| Class results | `GET .../{quizId}/results` | same | `QuizResults` |
| Publish | `POST .../{quizId}/results/publish` | not available | bodyless -> 204 |

V5 lists quiz list and additional mini endpoints differently from current code. Current mini results action is protected by `ClassroomMember`, whereas v5 permission summary anticipates creator/staff checking in service. Frontend should use returned 403/409 as authoritative and avoid hiding actions solely from role labels.

### 4.10 QuizResultsController

The quiz controllers currently own results actions. A frontend `QuizResultsController` is still useful for separation: `getMyResult`, `getClassResults`, `publishResults`, `getClassroomAnalytics(classroomId)`. Analytics route: `GET /classrooms/{classroomId}/analytics` -> `ClassroomAnalytics`.

### 4.11 IntegrityController

Methods: `reportEvent`, `getFlags`, `acceptFlag`, `rejectFlag` under `/classrooms/{classroomId}/quizzes/{quizId}`. POST `integrity-events` body `{quizQuestionId,type}` -> 204; GET `results/flags` -> `FlagsReport`; POST `results/flags/{answerId}/accept|reject` -> 204. Send `TabBlur` on app lifecycle loss during a Standard quiz; reconnect signal is server-side according to v5, so client should not invent an `AppReconnect` POST unless backend confirms it accepts that signal from clients.

## 5. SignalR controllers and persistence behavior

Hub classes are `ClassroomHub` and `QuizHub`, both authorized. Current paths are expected as `/hubs/classroom` and `/hubs/quiz` per v5; verify exact `MapHub` paths in `Program.cs` before wiring environments.

### 5.1 ClassroomHubController

Connect with bearer token via SignalR `accessTokenFactory`, which puts `access_token=<token>` in the hub URL query for WebSocket/SSE negotiation. Invoke `JoinClassroomGroup(classroomId)` only after connection; server verifies active membership. Invoke `LeaveClassroomGroup(classroomId)` when leaving classroom scope; stop/rebuild connection on logout or token refresh.

Current server methods: `JoinClassroomGroup(classroomId)`, `LeaveClassroomGroup(classroomId)`. Current notifier method names reveal likely event names: `AnnouncementPosted(classroomId, announcementDto)`, `AnnouncementPinned(classroomId, announcementId, pinned)`, `ReactionUpdated(classroomId, announcementId, counts)`, `MembershipChanged(classroomId,targetUserId,action)`, `MemberLeft(classroomId,userId)`, `ClassroomDeleted(classroomId,memberUserIds)`, `QuizOpened(classroomId,quizDto)`, `QuizScheduled(classroomId,quizDto)`, `QuizResultsPublished(classroomId,quizId)`, and legacy `MiniQuizStarted(classroomId,miniQuizId)`. The actual `ClassroomHub` client event strings should be treated as **unverified** until `ClassroomNotifier` send calls are checked and standardized. `AttachmentsAdded` is a v5 recommendation and does not exist in current notifier interface.

On a notification carrying an entity DTO, Brick upsert first, then update the visible Riverpod state. On ID-only or aggregate notifications, invalidate/refetch the relevant list/detail. `MembershipChanged`/`MemberLeft` for current user should refresh membership and disconnect classroom/quiz scope if access ended. `ClassroomDeleted` should remove classroom-scoped Brick rows and route out.

### 5.2 QuizHubController

Connect to `/hubs/quiz` with the same query token behavior. Invoke `JoinQuiz(quizId)`; server authorizes active member/session and adds staff to a staff-only group when relevant. Invoke `LeaveQuiz(quizId)` on quiz exit/end. Server restores live question state to caller via `StateRestored`.

Expected event payloads from `IQuizNotifier`: `QuizStarted(quizId,questionCount)`, `QuestionPushed(quizId,QuestionPushDto)`, `AnswerProgress(quizId,questionId,answered,participants)` for Standard staff only, and `QuizEnded(quizId)`. Mini notifier has start/push/end. Current source includes `MiniQuizStarted` at classroom notifier despite v5 saying it was removed; this and exact event casing must be reconciled against `QuizNotifier`/`ClassroomNotifier` sends. Question payload is `{quizId,questionId,index,total,text,options,endsAt}`. State restored payload is `{question:{...},selectedIndex}`.

For every received authoritative quiz event: upsert returned quiz/session-state entities if available; store current question/timeline in ephemeral Riverpod state (Brick may cache quiz metadata but should not persist a live timer as authoritative); recompute remaining time against server-provided `endsAt`; after reconnect wait for `StateRestored`. Submit answers only through REST. Hub disconnect/reconnect during Standard quiz may be reported through the integrity contract; v5 describes server-side reconnect capture.

## 6. Brick models and JSON mapping

Brick-backed models should mirror stable API data, not EF navigation graphs. Generate or hand-author `fromJson`/`toJson` according to installed Brick version; never serialize computed UI state, SAS URLs, access tokens, or a device absolute path into backend DTOs.

| Model | Key fields | JSON mapping / persistence |
|---|---|---|
| `UserProfileModel` | id,userName,pfpUrl,email,globalRole | same camelCase DTO; `toJson` writes only these fields |
| `ClassroomModel` | id,name,imageUrl,joinCode?,ownerId,ownerName,memberCount,createdAt | summary DTO; membership role stored in separate `ClassroomMembershipModel` if profile/member endpoint provides it |
| `ClassroomMemberModel` | userId,userName,pfpUrl?,role,status,joinedAt,restrictedUntil? | member DTO; tolerate absent `restrictedUntil` (v5/member DTO differs) |
| `JoinRequestModel` | id,userId,userName,pfpUrl?,globalRole,requestedAt,status? | API DTO has no status because list is pending only; only store status if supplied elsewhere |
| `AnnouncementModel` | id,classroomId,authorId,authorName,content,createdAt,isPinned,reactions,myReaction,attachments | API `AnnouncementDto` omits classroomId; attach route parent provides it when persisting |
| `AttachmentModel` | id,announcementId?,kind,fileName,contentType,sizeBytes,url? | API's checked-in DTO has a URL; v5 intended `imageUrl` and no document URL. Do not persist a private SAS URL. Convert API image URL to `imageUrl`; keep document blob metadata and fetch signed URL on demand when backend contract permits. |
| `QuestionModel` | id,authorId,text,options,correctIndex,status,topicId?,topicName?,createdAt | `QuestionDto`; only staff question-bank store includes correct answer; avoid exposing bank DTO to student quiz UI |
| `TopicModel` | id,name,activeQuestionCount | `TopicDto` |
| `QuizModel` | id,classroomId,title,timeLimitSeconds,scheduledAt,status,type,questionCount,startedById? | `QuizDto` plus classroomId from route; `quiz` wrapped inside `QuizDetail` |
| `QuizQuestionModel` | id,quizId?,orderIndex,text,options,correctIndex? | Backend detail currently exposes `correctIndex`; student live push omits it. Persist only what response contains and do not surface answer key during live run. |
| `PracticeQuestionModel` | id,text,options,correctIndex,topicId?,topicName? | local self-quiz cache only; answer key salt/hash also store separately if needed, never expose key in quiz runner widgets |
| `QuizResultsModel` | quizId,title,type,summary,participants,questions,resultsPublished,pendingReviewCount | DTO shape under §8. |
| `MyResultModel` | quizId,title,score,total,percent,review | DTO shape under §8. |
| `FlagsReportModel` | quizId,totalPending,flags | DTO shape under §8. |
| `ClassroomAnalyticsModel` | classroomId,totalEndedQuizzes,totalActiveStudents,students,hardestQuestions | DTO shape under §8. |

All API-backed models implement Brick identity on their stable ID and explicit `fromJson(Map<String,dynamic>)` / `toJson()`. Store server timestamps in UTC; display with device locale. Normalize enum strings case-insensitively; preserve unknown value as `unknown`/raw string rather than crashing on future backend enum additions.

### 6.1 Device attachment table

Use a separate local Brick model/table linked by `attachmentId` (and optionally a local relation to `AttachmentModel`):

```json
{
  "attachmentId": "server-id",
  "relativePath": "attachments/server-id.pdf",
  "downloadState": "downloaded",
  "downloadedAt": "2026-11-12T10:00:00Z",
  "sizeBytes": 12345
}
```

`AttachmentDownloadState` enum values are exactly `downloaded`, `downloading`, `notDownloaded`; `downloading` is transient UI state and need not be committed as durable state. The table's durable state is usually downloaded or notDownloaded. Resolve `relativePath` under app documents/support storage at runtime. Never save an absolute device path in a synced/server model. Images use their public URL and image cache, not this document download table.

Download flow: get fresh URL -> download to `.part` in app storage using unauthenticated blob client -> atomically rename -> save relative path + downloaded state -> open local file. On failure delete partial file and set `notDownloaded`. On startup derive downloaded state from both local record and file existence. When backend attachment list removes an ID, delete local row/file. Remove user-scoped local files on logout.

### 6.2 Representative JSON contracts

```json
{"token":"...","refreshToken":"...","expiresIn":"2026-11-12T12:00:00Z"}
{"id":"c1","name":"Biology 101","imageUrl":null,"joinCode":"AB12CD","ownerId":"u1","ownerName":"Ada","memberCount":12,"createdAt":"2026-11-12T10:00:00Z"}
{"id":"a1","authorId":"u1","authorName":"Ada","content":"Read chapter 2","createdAt":"2026-11-12T10:00:00Z","isPinned":false,"reactions":{"ThumbsUp":3},"myReaction":null,"attachments":[]}
{"id":"q1","title":"Cell structure","timeLimitSeconds":30,"scheduledAt":"2026-11-12T11:00:00Z","status":"Lobby","type":"Standard","questionCount":10,"startedById":null}
{"quizId":"q1","questionId":"qq1","index":0,"total":10,"text":"...","options":["A","B","C","D"],"endsAt":"2026-11-12T11:00:30Z"}
```

These examples illustrate DTO casing/shapes, not guaranteed production values. `QuizDto` as implemented does not include `classroomId`; scope is supplied by its route.

## 7. Hub and attachment contract gaps to settle before implementation

These are concrete differences between the architecture text and checked-in code. Frontend implementation should target one agreed contract, not guess:

1. Announcement attachment DTO and endpoints differ: v5 design uses upload declaration with content type, register path, list/download-url/delete; current implementation uses upload-urls `{fileName,sizeBytes}` then `/complete` `{fileName,blobPath}` and returns a single `url` DTO. Current code also stores private document SAS and public image URL behind the same DTO abstraction, which needs clarity before caching.
2. Current code has no standalone attachment list/download/delete routes and no `AttachmentsAdded` notification.
3. Current classroom image route/body differs from v5 (`image/get-url`, `/update` vs `image/upload-url`, classroom root update).
4. Student join flow uses `GET /classrooms/get-classrooms/{joinCode}` to resolve a classroom summary, then bodyless `POST /classrooms/{classroomId}/join-requests`; confirm this route and code format with the backend.
5. Practice uses GET with a JSON body. Confirm if Flutter should use GET body as implemented or backend will move the request to query/POST.
6. Exact `MapHub` route strings, event strings, payloads, and which notifier targets each hub must be confirmed against `Program.cs`, `ClassroomNotifier`, and `QuizNotifier`. Source currently contains `MiniQuizStarted`, contrary to v5 summary.
7. v5 says list mini quizzes and some result/review permissions, but current mini controller lacks list/publish and exposes results under a broader member policy; verify intended client-visible behavior.

## 8. DTO reference

Shapes below reflect DTOs in the repository unless marked as described in v5.

```text
AuthResult      { token, refreshToken, expiresIn }
UserProfile     { id, userName, pfpUrl?, email?, globalRole }
UploadUrl       { uploadUrl, blobPath, expiresAt }
ClassroomSummary{ id, name, imageUrl?, joinCode?, ownerId, ownerName, memberCount, createdAt }
ClassroomMember { userId, userName, pfpUrl?, role, status, joinedAt, restrictedUntil? }
JoinRequest     { id, userId, userName, pfpUrl?, globalRole, requestedAt }
Question        { id, authorId, text, options[], correctIndex, status, topicId?, topicName?, createdAt }
Topic           { id, name, activeQuestionCount }
Quiz            { id, title, timeLimitSeconds, scheduledAt, status, type, questionCount, startedById? }
QuizDetail      { quiz: Quiz, questions: [{id,orderIndex,text,options,correctIndex}] }
MyResult        { quizId,title,score,total,percent,review:[{questionId,index,text,options,correctIndex,selectedIndex?,isCorrect,rejected}] }
QuizResults     { quizId,title,type,summary,participants,questions,resultsPublished,pendingReviewCount }
FlagsReport     { quizId,totalPending,flags:[{flag,questions:[{questionId,questionIndex,questionText,students:[{answerId,userId,userName,selectedIndex,isCorrect,answeredAt,secondsAfterBlur?,reviewState}]}]}] }
Analytics       { classroomId,totalEndedQuizzes,totalActiveStudents,students:[{userId,userName,pfpUrl?,quizzesTaken,averagePercent?,bestPercent?,worstPercent?,attempts[]}],hardestQuestions:[{sourceQuestionId,questionText,timesShown,timesAnswered,timesCorrect,percentCorrect,appearedInQuizIds[]}] }
```

## 9. UX states and role-aware behavior

- Roles are global `Tutor|Student`; classroom roles `Owner|AssistantTutor|Monitor|Student`; membership `Active|Banned`; join request `Pending|Approved|Rejected`. Tutors may create classrooms and join existing ones as `AssistantTutor`; students may join as `Student` and can be promoted to `Monitor`. Classroom creation is tutor-only, while both roles may join by code; the backend remains the final permission authority.
- Use server permissions as final authority. Role-aware UI may hide unavailable actions, but must handle 403 after stale role/cache state.
- Every list/detail screen supports cached content, loading refresh, empty, offline/stale, and retry states. Mutations use optimistic UI only when rollback is reliable; otherwise await server response.
- Standard quiz results remain gated until published; mini results are immediately visible per v5, subject to actual backend behavior. Integrity review actions are staff-only and publish must show a clear pending-review conflict.
- Quiz timer display is derived from server `endsAt`; client timer is visual only. Reconnected clients rehydrate from `StateRestored`.

## 10. Suggested Flutter package boundaries

```text
lib/
  app/ (router, theme, app bootstrap, providers)
  core/network/ (Dio clients, auth interceptor, API errors)
  core/storage/ (Brick store, secure token store, attachment file store)
  core/realtime/ (SignalR connection factory, lifecycle)
  features/{auth,home,classrooms,members,announcements,attachments,question_bank,
            practice,quizzes,results,integrity,analytics,profile}/
    data/ (DTOs, models, repositories/controllers)
    application/ (Riverpod notifiers/providers)
    presentation/ (screens/widgets)
```

Exact Brick adapters, SQLite/Drift backing configuration, router, and package versions should follow the Flutter project's chosen versions; no Flutter project/package manifest exists in this repository yet.

