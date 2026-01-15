import SwiftUI
import Observation

protocol ViewModelProtocol: AnyObject, Observable {
    associatedtype Init: Equatable
    init(_ initializer: Init)
}


class Box<Wrapped> {
    var wrapped: Wrapped
    init(_ wrapped: Wrapped) {
        self.wrapped = wrapped
    }
}

@propertyWrapper
struct ViewModel<VM: ViewModelProtocol>: DynamicProperty {
    var initializer: VM.Init
    @State private var viewModel: Box<VM?> = Box(nil)
    @State private var previousValue: Box<VM.Init?> = Box(nil)

    init(_ initializer: VM.Init) {
        self.initializer = initializer
    }

    var wrappedValue: VM {
        viewModel.wrapped!
    }

    var projectedValue: Bindable<VM> {
        Bindable(wrappedValue)
    }

    func update() {
        // todo duplication
        guard viewModel.wrapped != nil else {
            viewModel.wrapped = VM(initializer)
            previousValue.wrapped = initializer
            return
        }
        guard initializer != previousValue.wrapped else {
            return
        }
        self.viewModel.wrapped = VM(initializer)
        previousValue.wrapped = initializer
    }
}

// user code

@ViewModelInit
@Observable
final class UserViewModel: ViewModelProtocol {
    var name: String
    var clicks = 0

    init(name: String, age: Int) {
        self.name = name
    }
}


struct UserView: View {
    @ViewModel var viewModel: UserViewModel
    init(initializer: UserViewModel.Init) {
        self._viewModel = .init(initializer)
    }

    var body: some View {
        VStack {
            Text(viewModel.name)
            Button("\(viewModel.clicks)") {
                viewModel.clicks += 1
            }
            Stepper("User clicks \(viewModel.clicks)", value: $viewModel.clicks)
        }

        .fixedSize()
    }
}

struct ContentView: View {
    @State var value = 0
    @State var toggle = false
    var body: some View {
        VStack {
            UserView(initializer: toggle ? .init(name: "Florian", age: 27): .init(name: "Chris", age: 27))
                .border(.blue)
            Stepper("Counter: \(value)", value: $value)
            Toggle("Switch user", isOn: $toggle)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
