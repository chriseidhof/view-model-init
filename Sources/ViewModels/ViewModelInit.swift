@attached(member, names: named(Init), named(init(_:)))
public macro ViewModelInit() = #externalMacro(
    module: "ViewModelsMacros",
    type: "ViewModelInitMacro"
)
