import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct ViewModelsPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        ViewModelInitMacro.self,
    ]
}
