# Symbol-Dual Tests (`Tests/SwiftUISymbolDualTests`)

- Pair each Swift test in `Tests/SwiftUISymbolDualTests` with a C stub in `Sources/SwiftUISymbolDualTestsSupport`, confirming the exact mangled symbol and owning binary (`SwiftUI` vs `SwiftUICore`) before declaring `DEFINE_SL_STUB_SLF` and matching its exact ABI in `@_silgen_name`:

  ```c
  DEFINE_SL_STUB_SLF(SwiftUITestStub_CGSizeHasZero, SwiftUI, $sSo6CGSizeV7SwiftUIE7hasZeroSbvg);
  ```

  ```swift
  extension CGSize {
      var swiftUI_hasZero: Bool {
          @_silgen_name("SwiftUITestStub_CGSizeHasZero") get
      }
  }
  ```

- Run the SwiftUI API and SwiftUI stub on identical fixtures to assert behavioral parity, guarding stubs with the narrowest required framework-version/availability check (keep fixed-value tests in unit-test targets).
- Verify with `git diff --check` and the narrowest `swift test --filter SwiftUISymbolDualTests` permitted by `AGENTS.md`.
