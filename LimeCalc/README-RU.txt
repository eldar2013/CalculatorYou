CalculatorYou • SwiftUI • iPhone • iOS 16+
Проект CalculatorYou для iPhone. Сборка IPA выполняется автоматически через GitHub Actions на macOS.
GitHub → Actions → Build CalculatorYou iOS → Artifacts → CalculatorYou-iOS-unsigned. IPA не подписан: для установки нужна подпись под ваше устройство.
На Mac с Xcode и XcodeGen: из LimeCalc выполните bash build.sh. Для запуска на iPhone откройте созданный LimeCalc.xcodeproj, в Signing & Capabilities выберите Team, задайте уникальный Bundle Identifier и нажмите Run.
⋮ — выбор формы, часы — история последних 50 вычислений. Нажмите запись, чтобы использовать результат. Для сброса нажмите AC. Процент для сложения и вычитания считается от левой части (200−10%=180).
