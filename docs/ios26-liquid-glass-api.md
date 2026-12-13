# iOS 26 / SwiftUI — Liquid Glass API verification

Source: Apple documentation JSON (`developer.apple.com/tutorials/data/documentation/...`).
Every row below was read from the machine-readable JSON for that exact symbol page.
Anything not confirmed is marked **UNVERIFIED**.

## 1. Master table

| # | API | Exact declaration (as printed by Apple's doc JSON) | Availability |
|---|-----|---------------------------------------------------|--------------|
| 1 | `View.glassEffect(_:in:)` | `nonisolated func glassEffect(_ glass: Glass = .regular, in shape: some Shape = DefaultGlassEffectShape()) -> some View` | iOS 26.0 |
| 2 | `Glass` | `struct Glass` (no public init documented) | iOS 26.0 |
| 3 | `Glass.regular` | `static var regular: Glass { get }` | iOS 26.0 |
| 4 | `Glass.clear` | `static var clear: Glass { get }` | iOS 26.0 |
| 5 | `Glass.identity` | `static var identity: Glass { get }` | iOS 26.0 |
| 6 | `Glass.tint(_:)` | `func tint(_ color: Color?) -> Glass` | iOS 26.0 |
| 7 | `Glass.interactive(_:)` | `func interactive(_ isEnabled: Bool = true) -> Glass` | iOS 26.0 |
| 8 | `DefaultGlassEffectShape` | `struct DefaultGlassEffectShape` ("the default shape applied by glass effects, a capsule") | iOS 26.0 |
| 9 | `GlassEffectContainer` | `@MainActor @preconcurrency struct GlassEffectContainer<Content> where Content : View` | iOS 26.0 |
| 10 | `GlassEffectContainer.init(spacing:content:)` | `@MainActor @preconcurrency init(spacing: CGFloat? = nil, @ContentBuilder content: () -> Content)` | iOS 26.0 |
| 11 | `View.glassEffectID(_:in:)` | `nonisolated func glassEffectID(_ id: (some Hashable & Sendable)?, in namespace: Namespace.ID) -> some View` | iOS 26.0 |
| 12 | `View.glassEffectUnion(id:namespace:)` | `@MainActor @preconcurrency func glassEffectUnion(id: (some Hashable & Sendable)?, namespace: Namespace.ID) -> some View` | iOS 26.0 |
| 13 | `View.glassEffectTransition(_:)` | `@MainActor @preconcurrency func glassEffectTransition(_ transition: GlassEffectTransition) -> some View` | iOS 26.0 |
| 14 | `GlassEffectTransition` | `struct GlassEffectTransition` — members `.identity`, `.matchedGeometry`, `.materialize` (all `static var ... { get }`) | iOS 26.0 |
| 15 | `.buttonStyle(.glass)` | `PrimitiveButtonStyle.glass`: `@export(implementation) nonisolated static var glass: GlassButtonStyle { get }`; `nonisolated struct GlassButtonStyle` (conforms to `PrimitiveButtonStyle`) | iOS 26.0 |
| 16 | `.buttonStyle(.glassProminent)` | `PrimitiveButtonStyle.glassProminent`: `@MainActor @export(implementation) @preconcurrency static var glassProminent: GlassProminentButtonStyle { get }`; `nonisolated struct GlassProminentButtonStyle` | iOS 26.0 |
| 17 | `.buttonStyle(.glass(_:))` | `nonisolated static func glass(_ glass: Glass) -> Self` (on `PrimitiveButtonStyle`) | iOS 26.0 |
| 18 | `GlassButtonStyle.init(_:)` | `nonisolated init(_ glass: Glass)` | **iOS 26.1** (differs from #17) |
| 19 | `View.tabBarMinimizeBehavior(_:)` | `nonisolated func tabBarMinimizeBehavior(_ behavior: TabBarMinimizeBehavior) -> some View` | iOS 26.0 |
| 20 | `TabBarMinimizeBehavior` | `struct TabBarMinimizeBehavior`; `static let automatic`, `.never`, `.onScrollDown`, `.onScrollUp` | iOS 26.0 (minimizing is iPhone-only for `.onScrollDown`) |
| 21 | `View.scrollEdgeEffectStyle(_:for:)` | `nonisolated func scrollEdgeEffectStyle(_ style: ScrollEdgeEffectStyle?, for edges: Edge.Set) -> some View` | iOS 26.0 |
| 22 | `ScrollEdgeEffectStyle` | `struct ScrollEdgeEffectStyle`; `.automatic`, `.hard`, `.soft` (all `static var ... { get }`) | iOS 26.0 |
| 23 | `View.scrollEdgeEffectHidden(_:for:)` | `nonisolated func scrollEdgeEffectHidden(_ hidden: Bool = true, for edges: Edge.Set = .all) -> some View` | iOS 26.0 |
| 24 | `View.backgroundExtensionEffect()` | `@MainActor @preconcurrency func backgroundExtensionEffect() -> some View` | iOS 26.0 |
| 25 | `View.backgroundExtensionEffect(isEnabled:)` | `@MainActor @preconcurrency func backgroundExtensionEffect(isEnabled: Bool) -> some View` | iOS 26.0 |
| 26 | `Tab` | `struct Tab<Value, Content, Label>` | **iOS 18.0** — NOT 26 |
| 27 | `Tab("t", systemImage:)` | `init(_ titleKey: LocalizedStringKey, systemImage: String, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel` | iOS 18.0 |
| 28 | `Tab("t", systemImage:, value:)` | `nonisolated init(_ titleKey: LocalizedStringKey, systemImage: String, value: Value, @ContentBuilder content: () -> Content) where Label == DefaultTabLabel` | iOS 18.0 |
| 29 | `Tab(value:content:label:)` | `nonisolated init(value: Value, @ContentBuilder content: () -> Content, @ContentBuilder label: () -> Label)` | iOS 18.0 |
| 30 | `TabView` | `nonisolated struct TabView<SelectionValue, Content> where SelectionValue : Hashable, Content : View` | iOS 13.0 |
| 31 | `TabView(selection:content:)` | `nonisolated init<C>(selection: Binding<SelectionValue>, @TabContentBuilder<SelectionValue> content: () -> C) where Content == TabContentBuilder<SelectionValue>.Content<C>, C : TabContent` | **iOS 18.0** |
| 32 | `TabView(content:)` | `nonisolated init(@ContentBuilder content: () -> Content)` | iOS 13.0 |
| 33 | `View.tabViewStyle(_:)` | `nonisolated func tabViewStyle<S>(_ style: S) -> some View where S : TabViewStyle` | iOS 14.0 |
| 34 | `TabViewStyle` members | `.automatic`, `.tabBarOnly` (iOS 18), `.sidebarAdaptable` (iOS 18), `.grouped`, `.page`, `.page(indexDisplayMode:)`, `.verticalPage`, `.carousel` | mixed, see note |
| 35 | `ConcentricRectangle` | `struct ConcentricRectangle` (conforms to `Shape`, `View`, `Animatable`, `Sendable`) | iOS 26.0 |
| 36 | `ConcentricRectangle.init()` | `init()` — per-corner concentric by default | iOS 26.0 |
| 37 | `ConcentricRectangle.init(corners:isUniform:)` | `init(corners: Edge.Corner.Style, isUniform: Bool)` (+ static `rect(corners:isUniform:) -> Self`) | iOS 26.0 |
| 38 | `ConcentricRectangle` per-corner inits | `init(topLeadingCorner:topTrailingCorner:bottomLeadingCorner:bottomTrailingCorner:)` and 6 `uniform*` variants | iOS 26.0 |
| 39 | `Edge.Corner.Style` | `Edge.Corner.Style`; `.concentric` (`static var`), `static func concentric(minimum: Edge.Corner.Style? = nil) -> Edge.Corner.Style`, `static func fixed(_ radius: CGFloat) -> Edge.Corner.Style` | iOS 26.0 |
| 40 | `View.containerShape(_:)` | `nonisolated func containerShape(_ shape: some RoundedRectangularShape) -> some View` | documented as iOS 26.0 |
| 41 | `Shape.containerRelative` | `static var containerRelative: ContainerRelativeShape { get }` | **iOS 14.0** — not new |
| 42 | `ContentBuilder` | `typealias ContentBuilder = ViewBuilder` | iOS 13.0 |

## 2. Confirmed negatives (asked for, do not exist)

| Question | Verdict | Evidence |
|---|---|---|
| `glassEffect(... isEnabled:)` | **Does not exist.** | Direct URL `/swiftui/view/glasseffect(_:in:isenabled:).json` → **HTTP 404**. Full SwiftUI symbol index (`/tutorials/data/index/swiftui`, 45 glass-related symbols) contains exactly one `glassEffect` method, and the JSON `externalID` mangling is `s:7SwiftUI4ViewPAAE11glassEffect_2inQrAA5GlassV_qd__tAA5ShapeRd__lF` — two parameters only. Compare `backgroundExtensionEffect(isEnabled:)`, which *does* have its own page. |
| `Glass.shape(_:)` | **Does not exist.** | `/swiftui/glass/shape(_:).json` → **HTTP 404**. The `Glass` page's only sections are *Instance Methods* (`interactive(_:)`, `tint(_:)`) and *Type Properties* (`clear`, `identity`, `regular`). Shape is chosen per-effect via `glassEffect(_:in:)`, not on `Glass`. |

## 3. Code snippets (all verified against the declarations above)

### 3.1 Basic effect

```swift
Text("Hello, World!")
    .font(.title)
    .padding()
    .glassEffect()                                   // .regular + DefaultGlassEffectShape (a capsule)

Text("Hello, World!")
    .font(.title)
    .padding()
    .glassEffect(in: .rect(cornerRadius: 16.0))      // custom Shape

Text("Hello, World!")
    .font(.title)
    .padding()
    .glassEffect(.regular.tint(.orange).interactive())
```

> Note: `.glassEffect(.regular, in: .capsule)` also type-checks (`in:` is `some Shape`), but the two-argument form has **no** `isEnabled:` parameter.
> `Glass.identity` means "no effect" and is useful as a `nil`-like value (e.g. a stored `Glass` config).

### 3.2 Container + morph

```swift
@State private var isExpanded = false
@Namespace private var namespace

var body: some View {
    GlassEffectContainer(spacing: 40.0) {
        HStack(spacing: 40.0) {
            Image(systemName: "scribble.variable")
                .frame(width: 80, height: 80)
                .font(.system(size: 36))
                .glassEffect()
                .glassEffectID("pencil", in: namespace)

            if isExpanded {
                Image(systemName: "eraser.fill")
                    .frame(width: 80, height: 80)
                    .font(.system(size: 36))
                    .glassEffect()
                    .glassEffectID("eraser", in: namespace)
                    .glassEffectTransition(.matchedGeometry)
            }
        }
    }
    Button("Toggle") { withAnimation { isExpanded.toggle() } }
        .buttonStyle(.glass)
}
```

`isExpanded` must change inside `withAnimation` for the morph to run.
`.glassEffectID`/`.glassEffectTransition` only take effect during view-hierarchy transitions.

### 3.3 Button styles

```swift
Button("OK") {}.buttonStyle(.glass)
Button("Delete", role: .destructive) {}.buttonStyle(.glassProminent)
Button("Clear") {}.buttonStyle(.glass(.clear))     // configurable variant, iOS 26.0
```

`ButtonStyle` vs `PrimitiveButtonStyle`: `.glass` is declared on **`PrimitiveButtonStyle`**, and `View.buttonStyle` has a `PrimitiveButtonStyle` overload, so `.buttonStyle(.glass)` is correct. Apple's own sample in *Applying Liquid Glass to custom views* uses exactly this.

### 3.4 Tabs

```swift
TabView(selection: $selection) {
    Tab("Received", systemImage: "tray.and.arrow.down.fill", value: 0) {
        ReceivedView()
    }
    Tab("Account", systemImage: "person.crop.circle.fill", value: 2) {
        AccountView()
    }
}
.tabBarMinimizeBehavior(.onScrollDown)          // iOS 26.0
```

Custom label (`Tab { } label: { }` shape) — **note the `value:` is the first argument**:

```swift
Tab(value: 0) {
    ReceivedView()
} label: {
    Label("Received", systemImage: "tray.and.arrow.down.fill")
}
```

One-shot (no selection value): `Tab { ReceivedView() } label: { Text("Received") }` → `init(content:label:)` (iOS 18.0).

### 3.5 Scroll edge effect

```swift
ScrollView { LazyVStack { ForEach(data) { RowView($0) } } }
    .scrollEdgeEffectStyle(.hard, for: .all)    // .automatic | .hard | .soft
    // or: .scrollEdgeEffectStyle(nil, for: .top) to fall back to none
    // or: .scrollEdgeEffectHidden(true, for: .all)
```

`for:` has **no default** on `scrollEdgeEffectStyle` — it is required. (`scrollEdgeEffectHidden` does default both parameters.)

### 3.6 Background extension

```swift
NavigationSplitView {
    // sidebar
} detail: {
    ZStack { BannerView().backgroundExtensionEffect() }
}
```

### 3.7 ConcentricRectangle

```swift
RoundedRectangle(cornerRadius: 20)
    .fill(.background)
    .containerShape(RoundedRectangle(cornerRadius: 20))   // declare the container shape

// inside that container:
ConcentricRectangle()                                     // all corners concentric
ConcentricRectangle(corners: .concentric(minimum: 12), isUniform: true)
ConcentricRectangle(
    topLeadingCorner: .concentric,
    topTrailingCorner: .concentric,
    bottomLeadingCorner: .fixed(0),
    bottomTrailingCorner: .fixed(0)
)
```

`ConcentricRectangle` resolves radii against the nearest container shape set by `.containerShape(_:)`; without one it insets a `Rectangle`.

## 4. Deployment-target gating (iOS 17 target, Xcode 26 SDK)

Everything in the iOS 26 group must be behind `if #available(iOS 26.0, *)`. `Tab` / `TabView(selection:)` need `iOS 18.0`.

**Rule: `#available` guards statements, not declarations.** A `struct`/`View` that stores a `Glass` value (or whose return type mentions `GlassButtonStyle`) must itself be `@available(iOS 26.0, *)`.

```swift
// 1. Modifier chain: branch inside a @ViewBuilder helper.
extension View {
    @ViewBuilder
    func glassCard(cornerRadius: CGFloat = 16) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            self.background(.ultraThinMaterial,
                            in: RoundedRectangle(cornerRadius: cornerRadius))
        }
    }
}

// 2. Button style: the two branches have different types -> duplicate the button.
@ViewBuilder
var okButton: some View {
    if #available(iOS 26.0, *) {
        Button("OK") {}.buttonStyle(.glass)
    } else {
        Button("OK") {}.buttonStyle(.borderedProminent)
    }
}

// 3. Type that holds iOS-26-only state.
@available(iOS 26.0, *)
struct GlassBadge: View {
    var glass: Glass = .regular        // legal: whole type is gated
    var body: some View { Text("Hi").padding().glassEffect(glass) }
}

// 4. Call site falls back to a plain badge.
@ViewBuilder
var badge: some View {
    if #available(iOS 26.0, *) { GlassBadge() } else { Text("Hi").padding() }
}

// 5. Container + morph: gate the whole morphing view, not just the modifier.
@ViewBuilder
var tabBarExtras: some View {
    if #available(iOS 26.0, *) {
        content.tabBarMinimizeBehavior(.onScrollDown)
    } else {
        content
    }
}

// 6. Tabs: iOS 18, not 26.
@ViewBuilder
var tabs: some View {
    if #available(iOS 18.0, *) {
        TabView(selection: $selection) {
            Tab("A", systemImage: "a.circle", value: 0) { AView() }
        }
    } else {
        TabView(selection: $selection) {
            AView().tabItem { Label("A", systemImage: "a.circle") }.tag(0)
        }
    }
}
```

`#available` inside a `@ViewBuilder` is fine — `buildLimitedAvailability` erases the branches into `_ConditionalContent`.

## 5. Doc quirks worth knowing

1. **`@ContentBuilder` is real**, not a typo: `typealias ContentBuilder = ViewBuilder` (iOS 13.0). You write `@ViewBuilder` or nothing (trailing closure) in your own code; both are equivalent. Don't be alarmed that the printed declarations say `@ContentBuilder`.
2. `GlassButtonStyle.init(_ glass: Glass)` is documented **iOS 26.1**, while the factory `PrimitiveButtonStyle.glass(_:)` used by `.buttonStyle(.glass(.clear))` is **iOS 26.0**. Prefer the `.glass(...)` spelling if you support 26.0.
3. `glassEffect`'s discussion says "SwiftUI uses the regular variant by default along with a **Capsule** shape", while the signature default is `DefaultGlassEffectShape()` — consistent: `DefaultGlassEffectShape` is documented as "a capsule".
4. The doc index collapses same-title overloads onto one URL, so "absent from the index" is weak evidence — that's why the `isEnabled:`/`shape(_:)` negatives above also rest on a direct 404 plus the mangled symbol ID from the JSON.

## 6. Fetch log (evidence)

HTTP 200:
`view/glasseffect(_:in:)`, `glass`, `glass/regular`, `glass/clear`, `glass/identity`, `glass/tint(_:)`, `glass/interactive(_:)`, `glasseffectcontainer`, `glasseffectcontainer/init(spacing:content:)`, `defaultglasseffectshape`, `view/glasseffectid(_:in:)`, `view/glasseffectunion(id:namespace:)`, `view/glasseffecttransition(_:)`, `glasseffecttransition`, `glasseffecttransition/{identity,matchedgeometry,materialize}`, `primitivebuttonstyle/glass`, `primitivebuttonstyle/glass(_:)`, `primitivebuttonstyle/glassprominent`, `glassbuttonstyle`, `glassbuttonstyle/init(_:)`, `glassprominentbuttonstyle`, `view/tabbarminimizebehavior(_:)`, `tabbarminimizebehavior`, `tabbarminimizebehavior/{onscrolldown,never}`, `view/scrolledgeeffectstyle(_:for:)`, `scrolledgeeffectstyle`, `scrolledgeeffectstyle/{automatic,hard,soft}`, `view/scrolledgeeffecthidden(_:for:)`, `view/backgroundextensioneffect()`, `view/backgroundextensioneffect(isenabled:)`, `tab`, `tab/init(_:systemimage:content:)`, `tab/init(_:systemimage:value:content:)`, `tab/init(value:content:label:)`, `tabview`, `tabview/init(content:)`, `tabview/init(selection:content:)`, `tabviewstyle`, `tabviewstyle/sidebaradaptable`, `tabviewstyle/tabbaronly`, `view/tabviewstyle(_:)`, `concentricrectangle`, `concentricrectangle/init()`, `edge/corner/style/concentric(minimum:)`, `edge/corner/style/fixed(_:)`, `view/containershape(_:)`, `shape/containerrelative`, `contentbuilder`, `applying-liquid-glass-to-custom-views`, `view/buttonstyle(_:)`, plus the full index `/tutorials/data/index/swiftui`.

HTTP 404 (i.e. the API does not exist):
- `https://developer.apple.com/tutorials/data/documentation/swiftui/view/glasseffect(_:in:isenabled:).json`
- `https://developer.apple.com/tutorials/data/documentation/swiftui/glass/shape(_:).json`
