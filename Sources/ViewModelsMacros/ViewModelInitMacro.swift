import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

struct ViewModelInitMacro: MemberMacro {
    static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        guard let initializer = findDesignatedInitializer(in: declaration) else {
            return []
        }

        let accessModifier = accessModifierText(for: declaration)
        let parameters = initializer.signature.parameterClause.parameters
        let parameterInfo = parameterMetadata(for: parameters)

        let initStruct = DeclSyntax(
            """
            \(raw: accessModifier)struct Init: Equatable {
            \(raw: initProperties(from: parameterInfo))
            }
            """
        )

        let convenienceInit = DeclSyntax(
            """
            \(raw: accessModifier)convenience init(_ value: Init) {
                self.init(\(raw: initializerArguments(from: parameterInfo)))
            }
            """
        )

        return [initStruct, convenienceInit]
    }
}

private struct ParameterInfo {
    let label: String?
    let name: String
    let type: String
    let defaultValue: String?
}

private func findDesignatedInitializer(
    in declaration: some DeclGroupSyntax
) -> InitializerDeclSyntax? {
    declaration.memberBlock.members.compactMap { member in
        member.decl.as(InitializerDeclSyntax.self)
    }
    .first { initializer in
        let hasConvenience = initializer.modifiers.contains { modifier in
            modifier.name.text == "convenience"
        }
        return !hasConvenience
    }
}

private func accessModifierText(for declaration: some DeclGroupSyntax) -> String {
    let modifier = declaration.modifiers.first { modifier in
        switch modifier.name.text {
        case "public", "open", "package":
            return true
        default:
            return false
        }
    }
    guard let modifier else {
        return ""
    }
    if modifier.name.text == "open" {
        return "public "
    }
    return "\(modifier.name.text) "
}

private func parameterMetadata(
    for parameters: FunctionParameterListSyntax
) -> [ParameterInfo] {
    var usedNames: Set<String> = []
    return parameters.enumerated().map { index, parameter in
        let labelText = parameter.firstName.text == "_" ? nil : parameter.firstName.text
        let rawName = parameter.secondName?.text ?? parameter.firstName.text
        let fallbackName = "value\(index)"
        let preferredName = rawName == "_" ? fallbackName : rawName
        let uniqueName = makeUniqueName(preferredName, used: &usedNames, fallback: fallbackName)
        let typeText = parameter.type.trimmedDescription
        let defaultValueText = parameter.defaultValue?.value.trimmedDescription

        return ParameterInfo(
            label: labelText,
            name: uniqueName,
            type: typeText,
            defaultValue: defaultValueText
        )
    }
}

private func makeUniqueName(
    _ name: String,
    used: inout Set<String>,
    fallback: String
) -> String {
    if !used.contains(name) {
        used.insert(name)
        return name
    }
    var counter = 1
    while used.contains("\(name)\(counter)") {
        counter += 1
    }
    let unique = "\(name)\(counter)"
    used.insert(unique)
    return unique
}

private func initProperties(from parameters: [ParameterInfo]) -> String {
    if parameters.isEmpty {
        return ""
    }
    return parameters
        .map { parameter in
            if let defaultValue = parameter.defaultValue {
                return "    var \(parameter.name): \(parameter.type) = \(defaultValue)"
            }
            return "    var \(parameter.name): \(parameter.type)"
        }
        .joined(separator: "\n")
}

private func initializerArguments(from parameters: [ParameterInfo]) -> String {
    return parameters.map { parameter in
        if let label = parameter.label {
            return "\(label): value.\(parameter.name)"
        }
        return "value.\(parameter.name)"
    }
    .joined(separator: ", ")
}
