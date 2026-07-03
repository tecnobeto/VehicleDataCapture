# iOS Guided Vehicle Data Capture Flow

A SwiftUI app that guides a user through reviewing vehicle data, collecting missing or
uncertain information, attaching supporting evidence, and submitting a final payload.
All backend calls are mocked.

## Setup & run
* **Requirements**: Xcode 26.5, iOS 26.5 SDK, Swift 5. No third-party dependencies or package
  resolution — a plain Xcode project.
* **Run the app**: open `VehicleDataCapture.xcodeproj`, choose an iPhone simulator (e.g. iPhone 17),
  and press `Cmd-R`.
* **Run the tests**: `Cmd-U`, or
  `xcodebuild -project VehicleDataCapture.xcodeproj -scheme VehicleDataCapture -destination 'platform=iOS Simulator,name=iPhone 17' test`.
* **Camera & VIN OCR**: the camera button only appears on a physical device (the simulator has no
  camera). On the simulator use **Library**. To try VIN OCR, add a VIN image with
  `xcrun simctl addmedia booted <image>.png`, then pick it on the VIN plate step.

## Features
* **Vehicle review** — mocked VIN, Year, Make, Model, each with a status (`confirmed` / `needsReview` /
  `missing` / `invalid`). `needsReview` and `missing` are editable and flagged; `confirmed` is trusted
  and read-only.
* **Guided evidence capture** — data-driven steps (VIN plate, Odometer, Exterior photo), each showing
  title, instruction, completion status, attach/select (Library or Camera), and a preview.
* **Validation gating** — Submit is disabled until every field is confirmed and every evidence step
  has an image.
* **Mock service** — loading and submission behind a protocol, with simulated latency and
  configurable per-operation failures.
* **Platform capabilities** — `PhotosPicker`, camera capture, `Vision` VIN OCR, image resize + JPEG
  compression.

## Demo
End-to-end flow:

1. **Load** — a spinner shows while the mock loads vehicle data; VIN and Year come back `confirmed`,
   Make `needsReview`, Model `missing`.
2. **Review** — edit the flagged fields and tap **Confirm** on each; the status pill turns green.
   Editing never auto-confirms — reviewing is an explicit tap.
3. **Evidence** — for each step, attach a photo via **Library** or **Camera**; a preview appears and
   the pill flips to **Attached**. On the VIN plate, Vision reads the plate and offers **Detected VIN → Apply**.
4. **Submit** — the button enables only once every field is confirmed and every step attached. Tapping
   it uploads all images in parallel, then submits; a **Submitted** alert shows the confirmation id and
   **Start new capture** resets the flow.

Happy-path walkthrough — [watch on YouTube](https://youtube.com/shorts/AdRYhgpJ-aM):

<a href="https://youtube.com/shorts/AdRYhgpJ-aM"><img src="https://img.youtube.com/vi/AdRYhgpJ-aM/hqdefault.jpg" width="320" alt="App flow — watch on YouTube"></a>

## Architecture
MVVM with a Repository and a Remote Data Source, organized as Clean Architecture layers.
Dependencies point inward: presentation depends on domain, data implements domain protocols, and the
domain imports no UIKit, SwiftUI, or data-layer types.

![Architecture flow](docs/architecture.svg)

* **Presentation** — SwiftUI views render state and forward intents; a single `@Observable`
  `VehicleCaptureViewModel` holds flow state and orchestration (no business rules).
* **Domain** (pure Swift) — models (`VehicleField`, `FieldStatus`, `EvidenceStep`), the derived
  `SubmissionPayload`, `SubmitCaptureUseCase`, `VehicleFieldValidator`, and the `VehicleRepository`
  protocol.
* **Data** — `VehicleRepositoryImpl` maps wire models to domain models and calls
  `RemoteVehicleDataSource`, whose concrete `MockRemoteVehicleDataSource` simulates latency/failures.

## Architecture notes

### 1. Data model
* **Field status** is a `FieldStatus` enum (`confirmed`, `needsReview`, `missing`, `invalid`).
  `confirmed` is trusted; the other three need user attention and are editable. A `VehicleField` is a
  `VehicleFieldKey` + optional value + status; the key is data-driven, so display name and validation
  rules hang off the enum.
* **Required evidence steps** are an `EvidenceKind` enum (VIN plate / Odometer / Exterior photo). An
  `EvidenceStep` models two phases: `isImageSelected` (the user chose an image) and `imageReference`
  (the object key set after upload). `EvidenceStep.requiredSteps` seeds one step per case.
* **The payload is derived, never stored** — `SubmissionPayload(fields:evidence:)` maps current state
  to fields (key/value/status), evidence completion, and image references, so it can't drift from the
  app state.
* **Adding a new required step** is one `EvidenceKind` case (plus its copy); `requiredSteps`,
  gating, and payload derivation pick it up with no UI wiring. A new field is one `VehicleFieldKey`
  case plus a validation rule.

### 2. State management
* **Source of truth** — the `VehicleCaptureViewModel` owns `fields` and `evidence`. Views are
  stateless renderers of that state.
* **Derived vs stored** — `canSubmit` and `canConfirm` are computed, not stored, so gates update
  automatically as state changes. Only genuine state (values, statuses, selected images) is stored.
* **Validation trigger** — editing a field changes only its value; confirming is an explicit action
  gated by `VehicleFieldValidator`. Whole-capture submittability lives in `SubmitCaptureUseCase.canSubmit`.
* **No business logic in views** — rules live in the domain (validator, use case); the view model
  orchestrates; views only bind and display. A single flow view model avoids cross-screen state syncing.

### 3. Platform capabilities
* **`PhotosPicker`** for the library — runs out of process, so no photo-library permission prompt is
  needed.
* **Camera capture** via a small `UIImagePickerController` wrapper (`CameraPicker`) with an
  `NSCameraUsageDescription`. Deliberately not a full AVFoundation stack — the spec says not to
  overbuild the capture layer.
* **`Vision` VIN OCR** (`VNRecognizeTextRequest`) on the VIN-plate photo, surfaced as a "Detected VIN"
  suggestion the user can apply.
* **Image resize + compression** — 1600px longest side + JPEG 0.8 before upload/OCR.
* **Tradeoffs / with more time**: the VIN detector is a simple 17-char heuristic (no VIN checksum or
  character-set rules); resize/quality are fixed defaults; recognition runs off the main actor but has
  no progress/error UI.

### 4. Backend handoff
The mock stands in for a real backend; the data source is shaped for how images actually ship over REST.
* **Payload shape** — `SubmissionPayload` carries vehicle fields, their statuses, evidence-step
  completion, and each image's reference (object key). No raw image bytes are in the JSON.
* **Images** upload separately as `multipart/form-data` via `uploadEvidenceImage`; object storage
  (S3 / Blob) returns a key that becomes `EvidenceStep.imageReference` and links the image to the capture.
* **Upload timing** — deferred and parallel: images upload at submit via `async let`; only when every
  key is returned is the submission sent. If any upload fails, submit fails and nothing is sent.
* **Loading / failure / retry** — load has a Retry; submit re-enables on failure; a real version would
  add per-image retry/backoff and resumable uploads for partial-success recovery.
* **What the backend needs** — the fields + statuses to validate/extract, and the image keys to fetch
  the stored blobs. A pre-signed-URL flow (upload straight to storage) would swap only the data source.

**What the app receives** — on load, the backend-provided vehicle (`VehicleResponseDataModel`); some
fields arrive untrusted:

```json
{
  "fields": [
    { "key": "vin",   "value": "1HGCM82633A004352", "status": "confirmed" },
    { "key": "year",  "value": "2019",              "status": "confirmed" },
    { "key": "make",  "value": "Honda",             "status": "needsReview" },
    { "key": "model", "value": null,                "status": "missing" }
  ]
}
```

Each image upload returns its stored object key (e.g. `"s3://evidence/vinPlate/6F3A…​.jpg"`), and the
final submit returns an acknowledgement (`SubmissionResponseDataModel`):

```json
{ "confirmationId": "MOCK-9F2A1C7B" }
```

**What the app sends** — the derived `SubmissionPayload` (all fields confirmed by the user, every step
attached with its image key):

```json
{
  "fields": [
    { "key": "vin",   "value": "1HGCM82633A004352", "status": "confirmed" },
    { "key": "year",  "value": "2019",              "status": "confirmed" },
    { "key": "make",  "value": "Honda",             "status": "confirmed" },
    { "key": "model", "value": "Civic",             "status": "confirmed" }
  ],
  "evidence": [
    { "kind": "vinPlate",      "completed": true, "imageReference": "s3://evidence/vinPlate/6F3A….jpg" },
    { "kind": "odometer",      "completed": true, "imageReference": "s3://evidence/odometer/1B08….jpg" },
    { "kind": "exteriorPhoto", "completed": true, "imageReference": "s3://evidence/exteriorPhoto/A7C2….jpg" }
  ]
}
```

### 5. Production readiness (what I'd add with more time)
* **Split the architecture further as the flow grows** — introduce a thin view model per screen
  (Review / Evidence / Submit) that delegates flow-level truth to a shared store, and break work into
  more single-responsibility use cases (e.g. `LoadVehicle`, `UploadEvidence`, `ValidateField`,
  `SubmitCapture`) so each has one clear job and is independently testable. Kept as one view model and
  one use case here because the current scope doesn't justify the indirection.
* **Accessibility** — full VoiceOver labels/values, Dynamic Type sizing, larger tap targets.
* **Permission-denied states** — detect denied camera/photo access and guide the user to Settings.
* **Poor image quality** — blur/legibility checks with a re-shoot prompt; VIN checksum validation.
* **Upload retries** — per-image retry with backoff, resumable uploads, partial-success handling.
* **Analytics & error logging** — funnel/step events and structured error reporting.
* **Privacy / security** — strip EXIF/GPS metadata before upload, auth tokens, TLS pinning, PII handling.
* **Testing** — UI tests for the end-to-end flow and snapshot tests, on top of the unit tests below.

## Assumptions, tradeoffs & shortcuts
* The backend is fully mocked (`MockRemoteVehicleDataSource`); latency and failures are simulated and
  configurable (`failures: [.submit: .server]`).
* "Upload" returns a fake object key — no real storage or networking.
* Evidence steps are app-defined, not backend-driven.
* Confirmed fields are locked (per spec); the one exception is applying an OCR-detected VIN, which
  returns the VIN field to needs-review for re-confirmation.
* One flow-scoped view model and one use case, chosen deliberately for this scope (see note 5).
* VIN OCR uses a 17-char alphanumeric heuristic; resize (1600px) and JPEG quality (0.8) are fixed defaults.
* Camera is device-only; the simulator uses the library.

## Tests
Unit tests use Swift Testing and cover the domain, data, and presentation logic (run with `Cmd-U`).

* **Domain** — `VehicleFieldValidator` (VIN / year / make / model rules, pinned year),
  `SubmissionPayload` derivation, `SubmitCaptureUseCase` (gating, `.incomplete` guard, submission,
  error wrapping), model computed properties.
* **Data** — `VehicleRepositoryImpl` mapping (known fields, unknown status → needs review, unknown
  keys dropped, kind forwarded, confirmation id mapped) and `MockRemoteVehicleDataSource` per-operation
  failures.
* **Presentation** — `VisionVINTextRecognizer.vinCandidate` (VIN extraction) and the view model's VIN
  detect / apply behavior (stub recognizer).
* **Test doubles** — `SpyVehicleRepository` / `SpyRemoteVehicleDataSource` / `StubVINTextRecognizer` in `Support/`.

`VehicleCaptureFlowView` also ships `#Preview`s for the happy path, load failure, and submit failure.
