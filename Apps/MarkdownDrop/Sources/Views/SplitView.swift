import SwiftUI
import AppKit

/// A simple horizontal split view for macOS
struct SplitView<Left: View, Right: View>: View {
    @State private var dividerPosition: CGFloat = 0.5
    @State private var isDragging = false
    @State private var initialPosition: CGFloat = 0
    
    let leftView: Left
    let rightView: Right
    
    init(@ViewBuilder left: () -> Left, @ViewBuilder right: () -> Right) {
        self.leftView = left()
        self.rightView = right()
    }
    
    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 0) {
                leftView
                    .frame(width: geometry.size.width * dividerPosition)
                    .background(Color.clear)
                
                // Divider
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 1)
                    .onHover { hovering in
                        if hovering {
                            NSCursor.resizeLeftRight.set()
                        } else {
                            NSCursor.arrow.set()
                        }
                    }
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                if !isDragging {
                                    initialPosition = dividerPosition
                                    isDragging = true
                                }
                                
                                let delta = value.translation.width / geometry.size.width
                                let newPosition = max(0.1, min(0.9, initialPosition + delta))
                                dividerPosition = newPosition
                            }
                            .onEnded { _ in
                                isDragging = false
                            }
                    )
                
                rightView
                    .frame(width: geometry.size.width * (1 - dividerPosition))
                    .background(Color.clear)
            }
        }
    }
}

struct SplitView_Previews: PreviewProvider {
    static var previews: some View {
        SplitView {
            Text("Left")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.blue.opacity(0.1))
        } right: {
            Text("Right")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.red.opacity(0.1))
        }
        .frame(width: 400, height: 300)
    }
}
