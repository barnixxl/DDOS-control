import SwiftUI

@available(iOS 15.0, *)
struct LaunchScreen: View {
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    @State private var rotation: Double = -30
    @State private var iconScale: CGFloat = 1
    @State private var showText = false
    @State private var textOffset: CGFloat = 50
    @State private var pulseEffect = false
    @State private var shieldRotation: Double = 0
    @State private var gradientOffset: CGFloat = 0
    
    let onComplete: () -> Void
    
    var body: some View {
        ZStack {
            // Animated gradient background
            AnimatedGradientBackground(offset: $gradientOffset)
            
            VStack(spacing: 30) {
                Spacer()
                
                // Main icon with animations
                ZStack {
                    // Outer glow rings
                    ForEach(0..<3) { i in
                        Circle()
                            .stroke(Color.blue.opacity(0.3 - Double(i) * 0.1), lineWidth: 2)
                            .frame(width: 200 + CGFloat(i * 40), height: 200 + CGFloat(i * 40))
                            .scaleEffect(pulseEffect ? 1.2 : 1.0)
                            .opacity(pulseEffect ? 0 : 0.5)
                            .animation(
                                .easeInOut(duration: 2)
                                .repeatForever(autoreverses: false)
                                .delay(Double(i) * 0.3),
                                value: pulseEffect
                            )
                    }
                    
                    // Shield background
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.blue.opacity(0.3), Color.purple.opacity(0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 180, height: 180)
                        .rotation3DEffect(.degrees(shieldRotation), axis: (x: 0, y: 1, z: 0))
                    
                    // App icon placeholder with shield symbol
                    ZStack {
                        RoundedRectangle(cornerRadius: 30)
                            .fill(
                                LinearGradient(
                                    colors: [Color.blue, Color.purple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 150, height: 150)
                        
                        Image(systemName: "shield.checkered")
                            .font(.system(size: 80))
                            .foregroundColor(.white)
                    }
                    .shadow(color: .blue.opacity(0.5), radius: 20, x: 0, y: 10)
                    .scaleEffect(scale)
                    .opacity(opacity)
                    .rotation3DEffect(.degrees(rotation), axis: (x: 0, y: 1, z: 0))
                    .scaleEffect(iconScale)
                }
                
                // App name with animation
                VStack(spacing: 8) {
                    Text("DDoS")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .purple],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    
                    Text("Control")
                        .font(.system(size: 36, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                }
                .opacity(showText ? 1 : 0)
                .offset(y: textOffset)
                
                // Tagline
                Text("Мониторинг серверов")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
                    .opacity(showText ? 1 : 0)
                .offset(y: textOffset)
                
                Spacer()
                
                // Loading indicator
                VStack(spacing: 12) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.2)
                    
                    Text("Загрузка...")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }
                .opacity(showText ? 1 : 0)
                
                Spacer()
            }
        }
        .ignoresSafeArea()
        .onAppear {
            startAnimation()
        }
    }
    
    private func startAnimation() {
        // Start pulse effect
        pulseEffect = true
        
        // Animate gradient
        withAnimation(.linear(duration: 3).repeatForever(autoreverses: true)) {
            gradientOffset = 200
        }
        
        // Shield rotation
        withAnimation(.easeInOut(duration: 1.5)) {
            shieldRotation = 360
        }
        
        // Icon appears with scale and rotation
        withAnimation(.spring(response: 0.8, dampingFraction: 0.6)) {
            scale = 1.0
            opacity = 1.0
            rotation = 0
        }
        
        // Icon pulse
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.easeInOut(duration: 0.3)) {
                iconScale = 1.1
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.easeInOut(duration: 0.3)) {
                    iconScale = 1.0
                }
            }
        }
        
        // Text appears
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation(.easeOut(duration: 0.6)) {
                showText = true
                textOffset = 0
            }
        }
        
        // Complete after animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            withAnimation(.easeInOut(duration: 0.5)) {
                opacity = 0
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                onComplete()
            }
        }
    }
}

@available(iOS 15.0, *)
struct AnimatedGradientBackground: View {
    @Binding var offset: CGFloat
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Base dark background
                Color(red: 0.05, green: 0.05, blue: 0.15)
                    .ignoresSafeArea()
                
                // Animated gradient circles
                Circle()
                    .fill(Color.blue.opacity(0.3))
                    .frame(width: 300, height: 300)
                    .offset(x: -100 + offset * 0.3, y: -150)
                    .blur(radius: 60)
                
                Circle()
                    .fill(Color.purple.opacity(0.2))
                    .frame(width: 400, height: 400)
                    .offset(x: 100 - offset * 0.2, y: 100)
                    .blur(radius: 80)
                
                Circle()
                    .fill(Color.indigo.opacity(0.25))
                    .frame(width: 350, height: 350)
                    .offset(x: offset * 0.4, y: 200)
                    .blur(radius: 70)
            }
        }
    }
}
