//  Copyright © 2021 Andreas Link. All rights reserved.

import SwiftUI

struct BlocProvider<State: Equatable, Action, Environment>: View {
    /// Keeps the bloc together with the content that is connected to it.
    ///
    /// SwiftUI may recreate the provider at any time, but creates the holder only once.
    private final class Holder: ObservableObject {
        let content: AnyView

        init(content: AnyView) {
            self.content = content
        }
    }

    @StateObject private var holder: Holder

    init<Content: View>(
        initialState: State,
        reducer: AnyBlocReducer<State, Action, Environment>,
        environment: Environment,
        @ViewBuilder content: @escaping (Bloc<State, Action, Environment>) -> Content
    ) {
        self._holder = .init(
            wrappedValue: Holder(
                content: content(
                    Bloc(initialState: initialState, reducer: reducer, environment: environment)
                ).eraseToAnyView()
            )
        )
    }

    var body: some View {
        holder.content
    }
}
