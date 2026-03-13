/*
 
 ===================================================================================================================
 
 Part 1: CI/CD Pipeline Overview & Architecture

 What is CI/CD?

 Continuous Integration (CI): Automatically test code when developers push changes
 Continuous Deployment (CD): Automatically deploy builds to TestFlight/AppStore after successful tests
 Continuous Delivery: Prepare for deployment (manual release decision)
 
 ===================================================================================================================
 
 MARK: Part 2: Complete Step-by-Step CI/CD Implementation
 
 ---------------------------------------------------------------------------------------------------------------------
 ## Step 1: Choose Your Platform : Code
 
 Popular Options:
 ┌─────────────────┬──────────────┬────────────┬─────────────┐
 │ Platform        │ Free Tier    │ Apple Dev  │ Setup Time  │
 ├─────────────────┼──────────────┼────────────┼─────────────┤
 │ GitHub Actions  │ Generous     │ Good       │ Easy        │
 │ Fastlane        │ Free/OSS     │ Best       │ Medium      │
 │ Jenkins         │ Free/OSS     │ Good       │ Complex     │
 │ Xcode Server    │ Paid         │ Native     │ Medium      │
 │ App Center      │ Limited      │ Good       │ Easy        │
 └─────────────────┴──────────────┴────────────┴─────────────┘
 
 Recommended: GitHub Actions + Fastlane (Best for teams, easy setup, GitHub integration)
 ---------------------------------------------------------------------------------------------------------------------
 
 
 Step 2: Project Setup & Configuration

 ##2.1 Create .gitignore for iOS
 *********************************
 
 # Build artifacts
 Build/
 DerivedData/
 *.xcarchive

 # CocoaPods
 Pods/
 Podfile.lock

 # Xcode
 *.xcodeproj/xcuserdata/
 *.xcworkspace/xcuserdata/
 xcuserdata/

 # Secrets
 Certificates/
 Profiles/
 *.p12
 *.mobileprovision
 .env

 # Dependencies
 .swiftpm/

 # Misc
 .DS_Store
 

 
 
## 2.2 Xcode Project Configuration
 *********************************
 
 // Info.plist or through Xcode
 // Ensure these are properly configured:

 // 1. Bundle Identifier: com.yourcompany.appname
 // 2. Team ID: ABC123DEFG
 // 3. Signing Certificate: Automatic/Manual
 // 4. Provisioning Profiles: App Store/AdHoc
 
 
 ---------------------------------------------------------------------------------------------------------------------
 
 Step 3: Setup Code Signing Certificates
 
 3.1 Generate Certificates (Manual Process)
 ******************************************************************
 
 # Option 1: Via App Store Connect
 1. Go to App Store Connect → Certificates, IDs & Profiles
 2. Create App ID if not exists
 3. Create signing certificates:
    - iOS App Development
    - iOS Distribution (App Store)
 4. Create provisioning profiles

 # Option 2: Via Command Line
 security create-keychain -p "$(security_password)" ~/Library/Keychains/build.keychain
 security unlock-keychain -p "$(security_password)" ~/Library/Keychains/build.keychain
 security import ~/Certificates.p12 -k ~/Library/Keychains/build.keychain -P "$(cert_password)" -T /usr/bin/codesign
 
 
 3.2 Install Certificates in CI (GitHub Actions)  |  YAML
 ******************************************************************
 
 # Store certificates as base64 in GitHub Secrets
 # Get base64: base64 -i Certificates.p12 | pbcopy

 # Then use in workflow:
 - name: Install Certificates
   run: |
     echo "${{ secrets.CERTIFICATES_P12 }}" | base64 -d > Certificates.p12
     security create-keychain -p "${{ secrets.KEYCHAIN_PASSWORD }}" build.keychain
     security unlock-keychain -p "${{ secrets.KEYCHAIN_PASSWORD }}" build.keychain
     security import Certificates.p12 -k build.keychain -P "${{ secrets.CERT_PASSWORD }}" -T /usr/bin/codesign
     security set-key-partition-list -S apple-tool:,apple: -k "${{ secrets.KEYCHAIN_PASSWORD }}" build.keychain
 
 
 ---------------------------------------------------------------------------------------------------------------------
 
 Step 4: Install Fastlane
 
 Fastlane automates iOS builds, signing, testing, and deployment.
 
 -------
 : bash
 -------
 
 # Install via Homebrew
 brew install fastlane

 # Or via gem
 sudo gem install fastlane -NV

 # Initialize in project
 cd /path/to/MyApp
 fastlane init
 
 
-----------
 Fastlane creates: code
-----------
 
 fastlane/
 ├── Fastfile         # CI/CD workflow definitions
 ├── Appfile          # App configuration
 ├── Matchfile        # Code signing management
 └── actions/         # Custom actions
 
 
 
 4.1 Configure Fastlane Files
 *******************************
 
 -----------
 fastlane/Appfile:
 Ruby
 -----------
 app_identifier "com.yourcompany.appname"
 apple_id "your-apple-id@example.com"
 team_id "ABC123DEFG"
 team_name "Your Team Name"
 
 
 -----------
 fastlane/Matchfile:
 Ruby
 -----------
 git_url("https://github.com/yourorg/certificates.git")
 git_branch("main")
 storage_mode("git")
 type("appstore")
 
 ---------------------------------------------------------------------------------------------------------------------
 
 Step 5: Create GitHub Actions Workflow
 
 ##Create .github/workflows/ios-ci-cd.yml:
 *********************************
 
 name: iOS CI/CD Pipeline

 on:
   push:
     branches: [ main, develop ]
   pull_request:
     branches: [ main, develop ]

 jobs:
   test:
     name: Run Tests
     runs-on: macos-latest
     
     steps:
       - uses: actions/checkout@v3
       
       - name: Set up Ruby
         uses: ruby/setup-ruby@v1
         with:
           ruby-version: '3.0'
           bundler-cache: true
       
       - name: Install dependencies
         run: |
           gem install fastlane
           cd fastlane && bundle install && cd ..
       
       - name: Run Unit Tests
         run: |
           fastlane test
       
       - name: Upload Coverage Reports
         uses: codecov/codecov-action@v3
         with:
           files: ./coverage.xml

   build:
     name: Build & Archive
     runs-on: macos-latest
     needs: test
     if: github.ref == 'refs/heads/main'
     
     steps:
       - uses: actions/checkout@v3
       
       - name: Install Certificates
         run: |
           echo "${{ secrets.CERTIFICATES_P12 }}" | base64 -d > Certificates.p12
           security create-keychain -p "${{ secrets.KEYCHAIN_PASSWORD }}" build.keychain
           security unlock-keychain -p "${{ secrets.KEYCHAIN_PASSWORD }}" build.keychain
           security import Certificates.p12 \
             -k build.keychain \
             -P "${{ secrets.CERT_PASSWORD }}" \
             -T /usr/bin/codesign
           security set-key-partition-list \
             -S apple-tool:,apple: \
             -k "${{ secrets.KEYCHAIN_PASSWORD }}" \
             build.keychain
       
       - name: Install Provisioning Profile
         run: |
           mkdir -p ~/Library/MobileDevice/Provisioning\ Profiles
           echo "${{ secrets.PROVISIONING_PROFILE }}" | base64 -d > ~/Library/MobileDevice/Provisioning\ Profiles/Profile.mobileprovision
       
       - name: Build Archive
         run: |
           fastlane build_for_testflight
       
       - name: Upload to TestFlight
         if: success()
         run: |
           fastlane upload_to_testflight
         env:
           APP_STORE_CONNECT_API_KEY_ID: ${{ secrets.APP_STORE_KEY_ID }}
           APP_STORE_CONNECT_API_KEY_ISSUER_ID: ${{ secrets.APP_STORE_KEY_ISSUER }}
           APP_STORE_CONNECT_API_KEY_KEY: ${{ secrets.APP_STORE_KEY }}

   deploy:
     name: Deploy to App Store
     runs-on: macos-latest
     needs: build
     if: github.ref == 'refs/heads/main' && startsWith(github.ref, 'refs/tags/')
     
     steps:
       - uses: actions/checkout@v3
       
       - name: Deploy to App Store
         run: |
           fastlane deploy_to_appstore
         env:
           APP_STORE_CONNECT_API_KEY_ID: ${{ secrets.APP_STORE_KEY_ID }}
           APP_STORE_CONNECT_API_KEY_ISSUER_ID: ${{ secrets.APP_STORE_KEY_ISSUER }}
           APP_STORE_CONNECT_API_KEY_KEY: ${{ secrets.APP_STORE_KEY }}

   notify:
     name: Notify Slack
     runs-on: macos-latest
     needs: [ test, build ]
     if: always()
     
     steps:
       - name: Slack Notification
         uses: slackapi/slack-github-action@v1
         with:
           webhook-url: ${{ secrets.SLACK_WEBHOOK }}
           payload: |
             {
               "text": "iOS Build ${{ job.status }}",
               "blocks": [
                 {
                   "type": "section",
                   "text": {
                     "type": "mrkdwn",
                     "text": "*iOS CI/CD Pipeline*\nStatus: ${{ job.status }}\nCommit: ${{ github.sha }}\nBranch: ${{ github.ref }}"
                   }
                 }
               ]
             }
 
 
 ---------------------------------------------------------------------------------------------------------------------
 

 Step 6: Setup Fastlane Lanes

 fastlane/Fastfile:
 *********************************
 
 default_platform(:ios)

 platform :ios do
   
   # Lane 1: Run Unit Tests
   lane :test do
     setup_ci if is_ci
     
     run_tests(
       workspace: "MyApp.xcworkspace",
       scheme: "MyApp",
       devices: ["iPhone 15"],
       configuration: "Debug",
       code_coverage: true,
       derived_data_path: "build",
       output_directory: "build/test-results",
       output_types: "junit",
       clean: true
     )
   end
   
   # Lane 2: Build for TestFlight
   lane :build_for_testflight do
     setup_ci if is_ci
     
     # Match certificates & provisioning profiles
     match(
       type: "appstore",
       readonly: is_ci,
       git_url: "https://github.com/yourorg/certificates.git"
     )
     
     # Build
     build_app(
       workspace: "MyApp.xcworkspace",
       scheme: "MyApp",
       configuration: "Release",
       output_directory: "build/ipa",
       output_name: "MyApp.ipa",
       derived_data_path: "build",
       destination: "generic/platform=iOS",
       export_method: "app-store",
       code_signing_identity: "Apple Distribution",
       provisioning_profile_specifier: "match AppStore com.yourcompany.appname",
       upload_bitcode: false,
       strip_swift_symbols: true
     )
     
     # Optional: Analyze with SonarQube
     sh("sonar-scanner -Dsonar.projectKey=myapp")
   end
   
   # Lane 3: Upload to TestFlight
   lane :upload_to_testflight do
     api_key = app_store_connect_api_key(
       key_id: ENV["APP_STORE_CONNECT_API_KEY_ID"],
       issuer_id: ENV["APP_STORE_CONNECT_API_KEY_ISSUER_ID"],
       key_content: ENV["APP_STORE_CONNECT_API_KEY_KEY"],
       in_house: false
     )
     
     upload_to_testflight(
       api_key: api_key,
       ipa: "build/ipa/MyApp.ipa",
       skip_waiting_for_build_processing: false,
       distribute_external: false
     )
     
     # Notify team
     slack(
       message: "✅ Build uploaded to TestFlight",
       success: true,
       slack_url: ENV["SLACK_WEBHOOK"]
     )
   end
   
   # Lane 4: Deploy to App Store
   lane :deploy_to_appstore do
     api_key = app_store_connect_api_key(
       key_id: ENV["APP_STORE_CONNECT_API_KEY_ID"],
       issuer_id: ENV["APP_STORE_CONNECT_API_KEY_ISSUER_ID"],
       key_content: ENV["APP_STORE_CONNECT_API_KEY_KEY"],
       in_house: false
     )
     
     deliver(
       api_key: api_key,
       ipa: "build/ipa/MyApp.ipa",
       skip_screenshots: true,
       skip_metadata: false,
       skip_app_rating_request: true,
       force: true,
       submit_for_review: true,
       automatic_release: true
     )
     
     slack(
       message: "🚀 App deployed to App Store",
       success: true
     )
   end
   
   # Lane 5: Lint & Code Quality
   lane :lint do
     # SwiftLint
     swiftlint(
       mode: :lint,
       ignore_exit_status: false,
       strict: true
     )
     
     # Code metrics
     sh("swiftformat --lint MyApp --check")
   end
   
   # Lane 6: Complete CI/CD Pipeline
   lane :ci do
     lint
     test
     build_for_testflight
     upload_to_testflight
   end

 end
 
 
 ---------------------------------------------------------------------------------------------------------------------
 
 Step 7: Configure GitHub Secrets

 Go to: GitHub Repository → Settings → Secrets and Variables → Actions
 
 Add these secrets:
 
 ------
 Code
 ------
 
 CERTIFICATES_P12          # Base64 encoded .p12 file
 KEYCHAIN_PASSWORD         # Password for keychain
 CERT_PASSWORD             # Certificate password
 PROVISIONING_PROFILE      # Base64 encoded .mobileprovision
 APP_STORE_KEY_ID          # App Store Connect API Key ID
 APP_STORE_KEY_ISSUER      # App Store Connect API Key Issuer ID
 APP_STORE_KEY             # Base64 encoded private key
 SLACK_WEBHOOK             # Slack webhook for notifications
 
 
 ---
 How to encode certificates:
 ---
 base64 -i Certificates.p12 | pbcopy
 base64 -i profile.mobileprovision | pbcopy
 
 
 ---------------------------------------------------------------------------------------------------------------------
 Step 8: Setup Code Quality & Testing

 8.1 SwiftLint Configuration
 ****************************
 ------
 .swiftlint.yml:
 ------
 
 
 included:
   - MyApp
 excluded:
   - Pods
   - Carthage

 opt_in_rules:
   - closure_spacing
   - comments
   - conditional_returns_on_newline
   - empty_count
   - empty_string
   - explicit_init
   - first_where
   - force_unwrapping
   - implicit_return
   - joined_default_parameter
   - let_var_whitespace
   - missing_docs
   - multiline_arguments
   - multiline_literal_brackets
   - multiple_closures_with_trailing_closure
   - no_extension_access_modifier
   - no_grouping_extension
   - number_separator
   - operator_usage_whitespace
   - operator_whitespace
   - overridden_super_call
   - override_in_extension
   - pattern_matching_keywords
   - preferring_assert
   - quick_discouraged_call
   - quick_discouraged_focused_test
   - redundant_nil_coalescing
   - shorthand_operator
   - sorted_first_last
   - sorted_imports
   - static_operator
   - switch_case_on_newline
   - trailing_closure
   - unavailable_function
   - unneeded_parentheses_in_closure_argument
   - untyped_error_in_catch
   - vertical_parameter_alignment_on_call
   - vertical_whitespace_closing_braces
   - vertical_whitespace_opening_braces
   - yoda_condition

 disabled_rules:
   - force_cast
   - force_try
   - function_parameter_count
   - large_tuple
   - line_length
   - nesting
   - todo
   - type_body_length
   - type_name

 line_length:
   warning: 150
   error: 200

 type_name:
   min_length: 4
   max_length: 40

 identifier_name:
   min_length:
     warning: 3
     error: 2
   max_length:
     warning: 40
     error: 60

 file_length:
   warning: 400
   error: 600

 function_body_length:
   warning: 50
   error: 100

 cyclomatic_complexity:
   warning: 10
   error: 20
 
 
 
 
 
 8.2 Unit Testing Setup
 ****************************
 
 ----
 UserViewModelTests.swift
 ---
 
 import XCTest
 @testable import MyApp

 final class UserViewModelTests: XCTestCase {
     
     var sut: UserViewModel!
     var mockRepository: MockUserRepository!
     
     override func setUp() {
         super.setUp()
         mockRepository = MockUserRepository()
         sut = UserViewModel(repository: mockRepository)
     }
     
     override func tearDown() {
         sut = nil
         mockRepository = nil
         super.tearDown()
     }
     
     func testFetchUsersSuccess() async {
         // Arrange
         let expectedUsers = [User(id: 1, name: "John")]
         mockRepository.mockUsers = expectedUsers
         
         // Act
         await sut.fetchUsers()
         
         // Assert
         XCTAssertEqual(sut.users, expectedUsers)
         XCTAssertNil(sut.error)
     }
     
     func testFetchUsersFailure() async {
         // Arrange
         mockRepository.mockError = NetworkError.serverError(statusCode: 500)
         
         // Act
         await sut.fetchUsers()
         
         // Assert
         XCTAssertTrue(sut.users.isEmpty)
         XCTAssertNotNil(sut.error)
     }
     
     func testPerformanceExample() {
         measure {
             // Put code to measure here
         }
     }
 }
 
 
 
 
 
 
 ---------------------------------------------------------------------------------------------------------------------
 Step 9: Create Release Process

 Semantic Versioning:
 ***********
 ---
 Code
 --
 
 MAJOR.MINOR.PATCH
 1.2.3

 MAJOR: Breaking changes
 MINOR: New features (backward compatible)
 PATCH: Bug fixes
 
 
 
 Create release via Fastlane:
 ***********
 ------
 Ruby
 ------
 
 
 lane :release do |options|
   version = options[:version]
   
   # Bump version
   increment_version_number(version_number: version)
   increment_build_number(build_number: latest_testflight_build_number + 1)
   
   # Commit changes
   sh("git add -A")
   sh("git commit -m 'Release version #{version}'")
   sh("git tag #{version}")
   sh("git push origin main --tags")
   
   # Build and deploy
   build_for_testflight
   upload_to_testflight
 end
 
 
 
 
 ---------------------------------------------------------------------------------------------------------------------
 
 Step 10: Monitoring & Post-Build Actions

 10.1 Slack Notifications
 *************************
 
 # In Fastfile
 slack(
   message: "Build #{lane_context[SharedValues::BUILD_NUMBER]} completed",
   success: true,
   slack_url: ENV["SLACK_WEBHOOK"],
   channel: "#ios-builds",
   use_webhook_configured_username_and_icon: true
 )
 
 
 
 
 10.2 Crash Reporting Integration
 ***********************************
 
 // In AppDelegate
 import Crashlytics

 @main
 class AppDelegate: UIResponder, UIApplicationDelegate {
     func application(
         _ application: UIApplication,
         didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
     ) -> Bool {
         FirebaseApp.configure()
         Crashlytics.crashlytics().setCrashlyticsCollectionEnabled(true)
         return true
     }
 }
 
 
 
 
 =========================================================================================================================================
 
 Part 3: Complete CI/CD Pipeline Diagram
 
 
 ┌─────────────────────────────────────────────────────────────────┐
 │                    Developer Workflow                            │
 ├─────────────────────────────────────────────────────────────────┤
 │  1. Code Commit → git push to main/develop                       │
 │  2. GitHub Actions Triggered                                    │
 │                                                                 │
 │  ┌─────────────────────────────────────────────────────────┐   │
 │  │ CI Stage (Continuous Integration)                        │   │
 │  │ ├─ Checkout Code                                         │   │
 │  │ ├─ Install Dependencies (CocoaPods/SPM)                 │   │
 │  │ ├─ Lint Code (SwiftLint, SwiftFormat)                   │   │
 │  │ ├─ Run Unit Tests                                        │   │
 │  │ ├─ Generate Coverage Reports                             │   │
 │  │ ├─ Static Analysis (SonarQube)                           │   │
 │  │ └─ Build for Testing                                     │   │
 │  └─────────────────────────────────────────────────────────┘   │
 │                           ↓                                      │
 │  ┌─────────────────────────────────────────────────────────┐   │
 │  │ Build Stage (Continuous Delivery)                        │   │
 │  │ ├─ Install Certificates & Signing                        │   │
 │  │ ├─ Resolve Provisioning Profiles                         │   │
 │  │ ├─ Compile & Archive for Release                         │   │
 │  │ ├─ Generate IPA                                          │   │
 │  │ └─ Upload to TestFlight                                  │   │
 │  └─────────────────────────────────────────────────────────┘   │
 │                           ↓                                      │
 │  ┌─────────────────────────────────────────────────────────┐   │
 │  │ QA/Testing Stage (Internal & External)                   │   │
 │  │ ├─ Internal Testing (dev team)                           │   │
 │  │ ├─ Beta Testing (external testers)                       │   │
 │  │ └─ Crash Reports & Analytics Review                      │   │
 │  └─────────────────────────────────────────────────────────┘   │
 │                           ↓                                      │
 │  ┌─────────────────────────────────────────────────────────┐   │
 │  │ Deploy Stage (Continuous Deployment)                     │   │
 │  │ ├─ Tag Release in Git                                    │   │
 │  │ ├─ Submit to App Store Review                            │   │
 │  │ ├─ Wait for App Store Approval                           │   │
 │  │ ├─ Auto Release (if approved)                            │   │
 │  │ └─ Notify Stakeholders                                   │   │
 │  └─────────────────────────────────────────────────────────┘   │
 │                           ↓                                      │
 │  ┌─────────────────────────────────────────────────────────┐   │
 │  │ Post-Deploy Monitoring                                   │   │
 │  │ ├─ Crash Reports (Crashlytics)                           │   │
 │  │ ├─ Performance Metrics (Firebase)                        │   │
 │  │ ├─ User Analytics                                        │   │
 │  │ └─ Rollback Plan (if issues detected)                    │   │
 │  └─────────────────────────────────────────────────────────┘   │
 │                                                                 │
 │  Notifications: Slack → Team Status Updates                     │
 └─────────────────────────────────────────────────────────────────┘
 
 
 
 ===================================================================================================================
 
 
 Part 4: Interview Questions on CI/CD for iOS
 
 
 Basic Level Questions

 Q1: What is CI/CD and why is it important for iOS development?
    ****************************************************************
 
 Answer: CI/CD stands for Continuous Integration and Continuous Deployment:

 Continuous Integration (CI): Developers integrate code multiple times daily. Each integration is automatically built, tested, and validated. Catches bugs early.

 Continuous Deployment (CD): Automatically deploy tested code to production (App Store) or staging (TestFlight) environments.

 Benefits:
 ------------------------------
 ---
 Code
 ----
 
 ✓ Early bug detection
 ✓ Reduced manual errors
 ✓ Faster release cycles
 ✓ Consistent builds
 ✓ Better code quality
 ✓ Improved team collaboration
 ✓ Reduced time-to-market
 ------------------------------
 
 
 
 Q2: What are the main steps in an iOS CI/CD pipeline?
 ****************************************************************
 ---
 Code
 ----
 1. Code Commit & Repository Push
 2. Build Trigger (GitHub Actions/Jenkins)
 3. Dependency Installation (CocoaPods/SPM)
 4. Code Linting (SwiftLint)
 5. Unit Testing
 6. Code Coverage Analysis
 7. Build Compilation
 8. Code Signing & Provisioning
 9. Archive for App Store
 10. Upload to TestFlight/App Store
 11. Notifications (Slack/Email)
 12. Post-Deployment Monitoring
 
 
 Q3: What is Fastlane and how does it help in CI/CD?
 ****************************************************************
 Answer: Fastlane is an open-source tool that automates tedious tasks like:
 
 ---
 Swift
 ----
 ✓ Building and signing apps
 ✓ Running tests
 ✓ Uploading to TestFlight/App Store
 ✓ Managing certificates and provisioning profiles
 ✓ Taking screenshots
 ✓ Managing beta versions

 // Example of running Fastlane lane
 fastlane ios upload_to_testflight
 
 
 
 
 Key Features:

 Simplifies complex workflows
 Reduces human error
 Easy integration with GitHub Actions
 Built-in Slack notifications
 Supports custom actions
 
 
 Q4: Explain code signing and provisioning profiles in the context of CI/CD.
 ****************************************************************
 
 Answer:
 ---
 Code
 ---
 
 Code Signing: Proves app authenticity & integrity
 ├─ Developer Certificate: Proves you are the developer
 ├─ Certificate Private Key: Signs the app
 ├─ App ID: Unique identifier
 └─ Provisioning Profile: Connects certificate, app ID, devices

 Provisioning Profile Types:
 ├─ Development: For testing on registered devices
 ├─ Ad Hoc: For distribution to specific devices
 └─ App Store: For final release

 CI/CD Approach (Using Match):
 1. Store certificates in private GitHub repo
 2. Fastlane Match downloads certificates on CI
 3. Uses certificates to sign app
 4. Encrypts sensitive data
 
 
 -----
 Secure Storage in CI:
 YAML
 -----
 # Never hardcode certificates!
 # Instead, use secrets:
 - name: Install Certificates
   run: |
     echo "${{ secrets.CERTIFICATES_P12 }}" | base64 -d > cert.p12
     security import cert.p12 -k ~/Library/Keychains/build.keychain
 
 
 
 Q5: What is the difference between TestFlight and App Store deployment?
 ****************************************************************
 Answer:
 -----
 Code
 ----
 ┌─────────────────┬──────────────────┬──────────────────┐
 │ Aspect          │ TestFlight       │ App Store        │
 ├─────────────────┼──────────────────┼──────────────────┤
 │ Purpose         │ Beta Testing     │ Production       │
 │ Users           │ Internal/Beta    │ Public           │
 │ App Review      │ No               │ Yes (24-48h)     │
 │ Device Limits   │ ~10k testers     │ Unlimited        │
 │ Rating/Reviews  │ No               │ Yes              │
 │ Version Control │ Latest + Archive │ Only Current     │
 │ Crash Reporting │ Yes              │ Yes              │
 │ Analytics       │ Limited          │ Full             │
 └─────────────────┴──────────────────┴──────────────────┘

 TestFlight: fastlane upload_to_testflight
 App Store:  fastlane deploy_to_appstore
 
 
 ===================================================================================================================
 
 Intermediate Level Questions
 
 Q6: How would you handle code coverage in a CI/CD pipeline?
 ****************************************************************
 Answer:
 ------
 Swift
 ------
 
 // 1. Enable code coverage in Xcode
 // Build Settings → Code Coverage: YES

 // 2. In Fastlane:
 lane :test do
   run_tests(
     workspace: "MyApp.xcworkspace",
     scheme: "MyApp",
     code_coverage: true,
     derived_data_path: "build",
     output_directory: "coverage"
   )
 end

 // 3. Upload to coverage service (Codecov, Coveralls)
 // In GitHub Actions:
 - uses: codecov/codecov-action@v3
   with:
     files: ./coverage/coverage.xml
     fail_ci_if_error: true
     minimum_coverage: 80

 // 4. Set minimum coverage threshold
 if coverage < 80% {
   fail_ci_job("Coverage below 80%")
 }
 
 

 
 Q7: Describe your strategy for handling secrets in CI/CD.
 ****************************************************************
 Answer:
 ---
 Code
 ---
 ❌ WRONG: Commit secrets to repository
 ❌ WRONG: Hardcode API keys in code
 ❌ WRONG: Share secrets via email/Slack

 ✅ RIGHT: Use CI/CD platform secrets management
 
 ------
 Best Practice:
 YAML
 ------
 
 # 1. Store in GitHub Secrets (encrypted)
 CERTIFICATES_P12: <base64-encoded>
 APP_STORE_KEY: <private-key>
 SLACK_WEBHOOK: <webhook-url>

 # 2. Access in workflows
 run: echo "${{ secrets.CERTIFICATE }}"

 # 3. Rotate regularly
 # 4. Audit access logs
 # 5. Use environment-specific secrets

 # 6. Never log secrets
 - run: |
     echo "Building app..."  # OK
     echo "${{ secrets.KEY }}"  # DON'T DO THIS!
     security import cert.p12 > /dev/null 2>&1  # Better
 
 
 -------
 Advanced: Use App Store Connect API Key
 Ruby
 -------
 
 # Safer than username/password
 api_key = app_store_connect_api_key(
   key_id: ENV["APP_STORE_KEY_ID"],
   issuer_id: ENV["APP_STORE_KEY_ISSUER"],
   key_content: ENV["APP_STORE_KEY"],  # Private key
   in_house: false
 )

 upload_to_testflight(api_key: api_key)
 
 
 Q8: How do you ensure only tested code reaches production?
 ****************************************************************
 Answer:
 ----
 Code
 ----
 
 Strategy: Progressive Rollout & Gate Checking

 ┌──────────────┐
 │ Git Commit   │
 └──────┬───────┘
        ↓
 ┌──────────────────────────┐
 │ Automated Tests (MUST)    │ ← Fails → Stop Pipeline
 │ ✓ Unit Tests             │
 │ ✓ Integration Tests      │
 │ ✓ UI Tests              │
 └──────┬───────────────────┘
        ↓
 ┌──────────────────────────┐
 │ Code Quality (MUST)       │ ← Fails → Stop Pipeline
 │ ✓ Linting (SwiftLint)    │
 │ ✓ Coverage > 80%         │
 │ ✓ SonarQube Analysis     │
 └──────┬───────────────────┘
        ↓
 ┌──────────────────────────┐
 │ Build & Sign (REQUIRED)   │
 │ ✓ Create IPA             │
 │ ✓ Code Signature Valid    │
 └──────┬───────────────────┘
        ↓
 ┌──────────────────────────┐
 │ TestFlight (BETA)         │
 │ ✓ Internal testers       │
 │ ✓ Monitor crashes        │
 │ ✓ Collect feedback       │
 └──────┬───────────────────┘
        ↓
 ┌──────────────────────────┐
 │ App Store (PRODUCTION)    │
 │ ✓ Manual approval        │
 │ ✓ Release notes ready    │
 └──────────────────────────┘
 
 
 
 -------------
 Implementation:
 YML
 -------------
 
 
 # GitHub Actions: Required Status Checks
 # Repository Settings → Branch Protection Rules → Require status checks

 jobs:
   test:
     runs-on: macos-latest
     steps:
       - run: fastlane test
   
   lint:
     runs-on: macos-latest
     steps:
       - run: fastlane lint
   
   build:
     needs: [test, lint]  # Wait for both to pass
     runs-on: macos-latest
     steps:
       - run: fastlane build_for_testflight
 
 
 
 
 Q9: How would you handle build failures in CI/CD?
 ****************************************************************
 Answer:
 
 ----
 Swift
 --------
 
 // 1. Immediate Notification
 - name: Notify on Failure
   if: failure()
   run: |
     curl -X POST ${{ secrets.SLACK_WEBHOOK }} \
       -H 'Content-type: application/json' \
       -d '{
         "text": "❌ Build Failed",
         "blocks": [
           {
             "type": "section",
             "text": {
               "type": "mrkdwn",
               "text": "Build #${{ github.run_number }}\nBranch: ${{ github.ref }}\nCommit: ${{ github.sha }}\n<${{ github.server_url }}/${{ github.repository }}/actions/runs/${{ github.run_id }}|View Details>"
             }
           }
         ]
       }'

 // 2. Detailed Error Logging
 - name: Upload Logs
   if: always()
   uses: actions/upload-artifact@v3
   with:
     name: build-logs
     path: build/logs/

 // 3. Retry Logic
 - name: Build with Retry
   run: |
     for i in {1..3}; do
       fastlane build_for_testflight && break
       echo "Attempt $i failed, retrying..."
       sleep 10
     done

 // 4. Conditional Deployment
 jobs:
   deploy:
     needs: build
     if: needs.build.result == 'success'  # Only if build succeeded
 
 
 ===================================================================================================================
 Advanced Level Questions
 
 Q10: Design a complete CI/CD pipeline for a production iOS app with multiple environments (Dev, Staging, Production).
 ************************************************************************************************************
 Answer:
 
 ---
 .yml
 ----
 
 name: Multi-Environment CI/CD Pipeline

 on:
   push:
     branches:
       - develop  # Dev environment
       - staging  # Staging environment
       - main     # Production environment
   pull_request:
     branches: [ develop, staging, main ]

 env:
   XCODE_VERSION: "15.1"
   RUBY_VERSION: "3.0"

 jobs:
   # ===== LINT & CODE QUALITY =====
   quality:
     name: Code Quality & Lint
     runs-on: macos-latest
     
     steps:
       - uses: actions/checkout@v3
       
       - name: SwiftLint
         run: |
           brew install swiftlint
           swiftlint lint --strict
       
       - name: SwiftFormat Check
         run: |
           brew install swiftformat
           swiftformat --lint MyApp --check
       
       - name: Duplicated Code Check
         run: |
           brew install cpd
           # Detect code duplication
   
   # ===== UNIT TESTS =====
   test:
     name: Unit Tests & Coverage
     runs-on: macos-latest
     needs: quality
     
     strategy:
       matrix:
         xcode-version: ["15.0", "15.1"]
     
     steps:
       - uses: actions/checkout@v3
       
       - name: Select Xcode Version
         run: sudo xcode-select -s /Applications/Xcode_${{ matrix.xcode-version }}.app
       
       - name: Run Tests
         run: |
           fastlane test
       
       - name: Upload Coverage
         uses: codecov/codecov-action@v3
         with:
           files: ./coverage/coverage.xml
           flags: unittests
           fail_ci_if_error: true
           minimum_coverage: 80
   
   # ===== INTEGRATION TESTS =====
   integration-tests:
     name: Integration Tests
     runs-on: macos-latest
     needs: quality
     
     steps:
       - uses: actions/checkout@v3
       
       - name: Setup Test Environment
         run: |
           pod install
           # Start mock server for tests
       
       - name: Run Integration Tests
         run: |
           fastlane test_integration
   
   # ===== BUILD DEV =====
   build-dev:
     name: Build for Dev Environment
     runs-on: macos-latest
     needs: [test, integration-tests]
     if: github.ref == 'refs/heads/develop'
     
     steps:
       - uses: actions/checkout@v3
       
       - name: Setup Environment
         run: |
           echo "ENVIRONMENT=dev" >> $GITHUB_ENV
           echo "APP_SCHEME=MyApp-Dev" >> $GITHUB_ENV
       
       - name: Install Certificates
         run: |
           ./.github/scripts/install-certificates.sh \
             "${{ secrets.DEV_CERTIFICATES_P12 }}" \
             "${{ secrets.KEYCHAIN_PASSWORD }}"
       
       - name: Build for Dev
         run: |
           fastlane ios build_dev
       
       - name: Upload Artifact
         uses: actions/upload-artifact@v3
         with:
           name: dev-build
           path: build/ipa/
   
   # ===== UPLOAD TO DEV TESTFLIGHT =====
   deploy-dev:
     name: Deploy to Dev TestFlight
     runs-on: macos-latest
     needs: build-dev
     if: success()
     
     steps:
       - uses: actions/checkout@v3
       
       - name: Download Build
         uses: actions/download-artifact@v3
         with:
           name: dev-build
       
       - name: Upload to TestFlight (Dev)
         run: |
           fastlane ios upload_to_testflight_dev
         env:
           APP_STORE_KEY_ID: ${{ secrets.APP_STORE_KEY_ID }}
           APP_STORE_KEY_ISSUER: ${{ secrets.APP_STORE_KEY_ISSUER }}
           APP_STORE_KEY: ${{ secrets.APP_STORE_KEY }}
       
       - name: Notify Dev Team
         if: success()
         uses: slackapi/slack-github-action@v1
         with:
           webhook-url: ${{ secrets.SLACK_DEV_WEBHOOK }}
           payload: |
             {
               "text": "✅ Dev build uploaded to TestFlight"
             }
   
   # ===== BUILD STAGING =====
   build-staging:
     name: Build for Staging Environment
     runs-on: macos-latest
     needs: [test, integration-tests]
     if: github.ref == 'refs/heads/staging'
     
     steps:
       - uses: actions/checkout@v3
       
       - name: Setup Environment
         run: |
           echo "ENVIRONMENT=staging" >> $GITHUB_ENV
           echo "APP_SCHEME=MyApp-Staging" >> $GITHUB_ENV
       
       - name: Install Certificates
         run: |
           ./.github/scripts/install-certificates.sh \
             "${{ secrets.STAGING_CERTIFICATES_P12 }}" \
             "${{ secrets.KEYCHAIN_PASSWORD }}"
       
       - name: Build for Staging
         run: |
           fastlane ios build_staging
       
       - name: Run UI Tests
         run: |
           fastlane test_ui
       
       - name: Upload Artifact
         uses: actions/upload-artifact@v3
         with:
           name: staging-build
           path: build/ipa/
   
   # ===== UPLOAD TO STAGING TESTFLIGHT =====
   deploy-staging:
     name: Deploy to Staging TestFlight
     runs-on: macos-latest
     needs: build-staging
     if: success()
     
     steps:
       - uses: actions/checkout@v3
       
       - name: Download Build
         uses: actions/download-artifact@v3
         with:
           name: staging-build
       
       - name: Upload to TestFlight (Staging)
         run: |
           fastlane ios upload_to_testflight_staging
         env:
           APP_STORE_KEY_ID: ${{ secrets.APP_STORE_KEY_ID }}
           APP_STORE_KEY_ISSUER: ${{ secrets.APP_STORE_KEY_ISSUER }}
           APP_STORE_KEY: ${{ secrets.APP_STORE_KEY }}
       
       - name: Create GitHub Release
         uses: softprops/action-gh-release@v1
         with:
           files: build/ipa/*.ipa
           tag_name: staging-${{ github.run_number }}
           draft: true
       
       - name: Notify QA Team
         uses: slackapi/slack-github-action@v1
         with:
           webhook-url: ${{ secrets.SLACK_QA_WEBHOOK }}
           payload: |
             {
               "text": "🧪 Staging build ready for QA"
             }
   
   # ===== BUILD PRODUCTION =====
   build-prod:
     name: Build for Production
     runs-on: macos-latest
     needs: [test, integration-tests]
     if: github.ref == 'refs/heads/main'
     
     steps:
       - uses: actions/checkout@v3
       
       - name: Verify Version Bump
         run: |
           # Ensure version was bumped in main
           NEW_VERSION=$(grep "MARKETING_VERSION" MyApp.xcodeproj/project.pbxproj | head -1)
           echo "Production Version: $NEW_VERSION"
       
       - name: Install Production Certificates
         run: |
           ./.github/scripts/install-certificates.sh \
             "${{ secrets.PROD_CERTIFICATES_P12 }}" \
             "${{ secrets.KEYCHAIN_PASSWORD }}"
       
       - name: Build for App Store
         run: |
           fastlane ios build_for_appstore
       
       - name: Security Scan
         run: |
           # Run security checks
           swift run swiftformat --lint MyApp
           swiftlint --strict
       
       - name: Upload Artifact
         uses: actions/upload-artifact@v3
         with:
           name: prod-build
           path: build/ipa/
   
   # ===== MANUAL APPROVAL FOR PRODUCTION =====
   approval:
     name: Production Release Approval
     runs-on: ubuntu-latest
     needs: build-prod
     if: github.ref == 'refs/heads/main'
     environment:
       name: production
       reviewers: ['@admin-team']
     
     steps:
       - name: Awaiting Approval
         run: echo "Waiting for production approval..."
   
   # ===== DEPLOY TO APP STORE =====
   deploy-prod:
     name: Deploy to App Store
     runs-on: macos-latest
     needs: [build-prod, approval]
     if: success()
     
     steps:
       - uses: actions/checkout@v3
       
       - name: Download Build
         uses: actions/download-artifact@v3
         with:
           name: prod-build
       
       - name: Submit to App Store
         run: |
           fastlane ios deploy_to_appstore
         env:
           APP_STORE_KEY_ID: ${{ secrets.APP_STORE_KEY_ID }}
           APP_STORE_KEY_ISSUER: ${{ secrets.APP_STORE_KEY_ISSUER }}
           APP_STORE_KEY: ${{ secrets.APP_STORE_KEY }}
       
       - name: Create Release Notes
         run: |
           VERSION=$(grep "MARKETING_VERSION" MyApp.xcodeproj/project.pbxproj | head -1 | cut -d'=' -f2 | tr -d ' ";')
           echo "# Release $VERSION" > RELEASE_NOTES.md
           git log $(git describe --tags --abbrev=0)..HEAD --oneline >> RELEASE_NOTES.md
       
       - name: Create GitHub Release
         uses: softprops/action-gh-release@v1
         with:
           files: build/ipa/*.ipa
           tag_name: v${{ env.VERSION }}
           body_path: RELEASE_NOTES.md
       
       - name: Notify Stakeholders
         uses: slackapi/slack-github-action@v1
         with:
           webhook-url: ${{ secrets.SLACK_GENERAL_WEBHOOK }}
           payload: |
             {
               "text": "🚀 Production build submitted to App Store"
             }
   
   # ===== MONITORING =====
   monitoring:
     name: Post-Deploy Monitoring
     runs-on: ubuntu-latest
     needs: deploy-prod
     if: success()
     
     steps:
       - name: Check Crash Reports
         run: |
           # Query Crashlytics API for crashes
           curl -X GET "https://api.firebase.google.com/crashlytics" \
             -H "Authorization: Bearer ${{ secrets.FIREBASE_TOKEN }}"
       
       - name: Monitor Performance
         run: |
           # Monitor Firebase performance metrics
           echo "Monitoring app performance..."
       
       - name: Alert on Issues
         if: failure()
         uses: slackapi/slack-github-action@v1
         with:
           webhook-url: ${{ secrets.SLACK_ALERTS_WEBHOOK }}
           payload: |
             {
               "text": "⚠️ Production monitoring alerts detected"
             }
 
    
                            

---------
  Corresponding Fastlane Lanes:
fastlane/Fastfile
---------

 

                            default_platform(:ios)

                            platform :ios do
                              
                              # Development Lane
                              lane :build_dev do
                                setup_ci if is_ci
                                
                                match(
                                  type: "development",
                                  app_identifier: "com.company.app.dev",
                                  readonly: is_ci
                                )
                                
                                build_app(
                                  workspace: "MyApp.xcworkspace",
                                  scheme: "MyApp-Dev",
                                  configuration: "Debug",
                                  destination: "generic/platform=iOS",
                                  export_method: "development",
                                  output_directory: "build/ipa",
                                  export_options: {
                                    provisioningProfiles: {
                                      "com.company.app.dev" => "match Development com.company.app.dev"
                                    }
                                  }
                                )
                              end
                              
                              lane :upload_to_testflight_dev do
                                api_key = app_store_connect_api_key(
                                  key_id: ENV["APP_STORE_KEY_ID"],
                                  issuer_id: ENV["APP_STORE_KEY_ISSUER"],
                                  key_content: ENV["APP_STORE_KEY"]
                                )
                                
                                upload_to_testflight(
                                  api_key: api_key,
                                  ipa: "build/ipa/MyApp.ipa",
                                  groups: ["Dev Team"]
                                )
                              end
                              
                              # Staging Lane
                              lane :build_staging do
                                setup_ci if is_ci
                                
                                match(
                                  type: "appstore",
                                  app_identifier: "com.company.app.staging",
                                  readonly: is_ci
                                )
                                
                                build_app(
                                  workspace: "MyApp.xcworkspace",
                                  scheme: "MyApp-Staging",
                                  configuration: "Release",
                                  destination: "generic/platform=iOS",
                                  export_method: "app-store",
                                  output_directory: "build/ipa"
                                )
                              end
                              
                              lane :upload_to_testflight_staging do
                                api_key = app_store_connect_api_key(
                                  key_id: ENV["APP_STORE_KEY_ID"],
                                  issuer_id: ENV["APP_STORE_KEY_ISSUER"],
                                  key_content: ENV["APP_STORE_KEY"]
                                )
                                
                                upload_to_testflight(
                                  api_key: api_key,
                                  ipa: "build/ipa/MyApp.ipa",
                                  groups: ["QA Team", "Beta Testers"]
                                )
                              end
                              
                              # Production Lane
                              lane :build_for_appstore do
                                setup_ci if is_ci
                                
                                match(
                                  type: "appstore",
                                  app_identifier: "com.company.app",
                                  readonly: is_ci
                                )
                                
                                increment_build_number
                                
                                build_app(
                                  workspace: "MyApp.xcworkspace",
                                  scheme: "MyApp",
                                  configuration: "Release",
                                  destination: "generic/platform=iOS",
                                  export_method: "app-store",
                                  output_directory: "build/ipa",
                                  strip_swift_symbols: true,
                                  upload_bitcode: false
                                )
                              end
                              
                              lane :deploy_to_appstore do
                                api_key = app_store_connect_api_key(
                                  key_id: ENV["APP_STORE_KEY_ID"],
                                  issuer_id: ENV["APP_STORE_KEY_ISSUER"],
                                  key_content: ENV["APP_STORE_KEY"]
                                )
                                
                                deliver(
                                  api_key: api_key,
                                  ipa: "build/ipa/MyApp.ipa",
                                  submit_for_review: true,
                                  automatic_release: false,
                                  force: true
                                )
                              end
                              
                              # Test Lanes
                              lane :test do
                                setup_ci if is_ci
                                
                                run_tests(
                                  workspace: "MyApp.xcworkspace",
                                  scheme: "MyApp",
                                  code_coverage: true,
                                  derived_data_path: "build",
                                  output_directory: "coverage",
                                  output_types: "junit"
                                )
                              end
                              
                              lane :test_integration do
                                setup_ci if is_ci
                                
                                run_tests(
                                  workspace: "MyApp.xcworkspace",
                                  scheme: "MyAppIntegrationTests",
                                  code_coverage: true
                                )
                              end
                              
                              lane :test_ui do
                                setup_ci if is_ci
                                
                                run_tests(
                                  workspace: "MyApp.xcworkspace",
                                  scheme: "MyAppUITests",
                                  devices: ["iPhone 15"]
                                )
                              end
                              
                            end



    
Q11: How would you implement a rollback strategy if something goes wrong in production?

 Answer:
----
swift
------
                            
                            // 1. Monitoring & Detection
                            // Use Firebase Crashlytics to monitor crashes
                            // Set up alerts for crash rate > threshold

                            // 2. Rollback Strategy
                            strategy: "Automatic Rollback"

                            // Option A: Scheduled Rollback
                            if crash_rate > 5% {
                              cancel_app_store_release()
                              notify_team_slack("Auto-rollback triggered")
                              deploy_previous_version()
                            }

                            // Option B: Manual Rollback
                            // Apple doesn't allow direct rollback, but you can:
                            // 1. Pull current version from App Store
                            // 2. Submit previous version as hotfix
                            // 3. User will see "Update Available" for the fixed version

                            // 3. Hotfix Pipeline
                            lane :hotfix do |options|
                              hotfix_branch = "hotfix/#{options[:version]}"
                              
                              # Create hotfix branch from main
                              sh("git checkout main")
                              sh("git pull origin main")
                              sh("git checkout -b #{hotfix_branch}")
                              
                              # Bump patch version
                              increment_version_number(
                                version_number: options[:version],
                                bump_type: "patch"
                              )
                              
                              # Merge and deploy
                              sh("git add -A")
                              sh("git commit -m 'Hotfix #{options[:version]}'")
                              sh("git push origin #{hotfix_branch}")
                              sh("git checkout main && git pull origin main")
                              sh("git merge --ff-only #{hotfix_branch}")
                              sh("git push origin main")
                              
                              build_for_appstore
                              deploy_to_appstore
                            end

                            // 4. Monitoring Post-Rollback
                            monitor_metrics = {
                              crash_rate: < 1%,
                              session_stability: > 99%,
                              api_latency: < 200ms,
                              user_retention: stable
                            }

                            if !all_metrics_healthy {
                              escalate_incident()
                            }
                            
                            


Q12: How do you optimize CI/CD pipeline for faster builds?
*************************************************************
Answer:
------
Ruby
------
                            
                            # 1. PARALLEL TESTING
                            # Run tests on multiple iOS versions simultaneously

                            strategy:
                              matrix:
                                xcode-version: ["15.0", "15.1"]
                                device: ["iPhone 15", "iPhone 15 Pro"]

                            # 2. CACHE DEPENDENCIES
                            - uses: actions/cache@v3
                              with:
                                path: Pods
                                key: ${{ runner.os }}-pods-${{ hashFiles('Podfile.lock') }}
                                restore-keys: |
                                  ${{ runner.os }}-pods-

                            # 3. INCREMENTAL BUILDS
                            # Only rebuild changed targets
                            lane :incremental_build do
                              build_app(
                                workspace: "MyApp.xcworkspace",
                                scheme: "MyApp",
                                incremental_build: true,
                                derived_data_path: "build"
                              )
                            end

                            # 4. USE PREBUILT FRAMEWORKS
                            # Store compiled frameworks in S3/artifacts
                            # Skip compilation if no source changes

                            # 5. REDUCE TEST SUITE
                            # Split tests into:
                            # - Unit Tests: Quick, run on every commit
                            # - Integration Tests: Slower, run on PR merge
                            # - UI Tests: Slowest, run before release

                            matrix:
                              test-type: ["unit", "integration"]
                              
                            jobs:
                              unit-tests:
                                runs-on: macos-latest
                                # Takes ~5 minutes
                              
                              integration-tests:
                                runs-on: macos-latest
                                if: github.event_name == 'pull_request'
                                # Takes ~15 minutes

                            # 6. DISABLE BITCODE (Already deprecated but mentioned for completeness)
                            build_app(
                              upload_bitcode: false
                            )

                            # 7. SKIP UNNECESSARY STEPS
                            if: github.event.pull_request.draft == false
                              # Skip for draft PRs

                            # 8. USE FASTER RUNNERS
                            runs-on: macos-13  # Faster than macos-12
                            # or use self-hosted runner with M1 Mac

                            # 9. ARTIFACT REUSE
                            # Build once, use artifact in multiple stages
                            artifacts:
                              build:
                                ipa: build/ipa/MyApp.ipa
                              
                              deploy-testflight:
                                needs: build
                                uses: build.ipa
                              
                              deploy-appstore:
                                needs: build
                                uses: build.ipa

                            # 10. BUILD CACHING STRATEGY
                            # Cache Swift Package Manager
                            - uses: actions/cache@v3
                              with:
                                path: .build
                                key: ${{ runner.os }}-spm-${{ hashFiles('Package.resolved') }}

                            # 11. NETWORK OPTIMIZATION
                            # Use CDN for downloading dependencies
                            # Cache npm/cocoapods locally

                            # 12. CLEAN UP ARTIFACTS
                            - name: Clean Up Artifacts
                              if: always()
                              run: |
                                rm -rf build/test-results
                                rm -rf ~/Library/Keychains/build.keychain
                            
                            
----
Expected Pipeline Times:
----
                            
                            Optimized Pipeline:
                            ├─ Lint:                 2 min
                            ├─ Unit Tests:           5 min
                            ├─ Integration Tests:    8 min (parallel)
                            ├─ Build:                3 min
                            ├─ Code Sign:            1 min
                            ├─ Upload:               2 min
                            └─ Total:               ~15 minutes (vs 30+ minutes without optimization)
                            
                            

Q13: How do you handle environment-specific configurations in a CI/CD pipeline?
******************************************************************
Answer:
--------
swift
------
            
                            // 1. ENVIRONMENT CONFIGURATION FILES
                            //
                            // Config/Development.xcconfig
                            name=Config/Development.xcconfig
                            BUNDLE_ID = com.company.app.dev
                            API_BASE_URL = https://api-dev.company.com
                            APP_NAME = MyApp Dev
                            LOG_LEVEL = DEBUG
                            ENABLE_ANALYTICS = YES

                            // Config/Staging.xcconfig
                            name=Config/Staging.xcconfig
                            BUNDLE_ID = com.company.app.staging
                            API_BASE_URL = https://api-staging.company.com
                            APP_NAME = MyApp Staging
                            LOG_LEVEL = INFO
                            ENABLE_ANALYTICS = YES

                            // Config/Production.xcconfig
                            name=Config/Production.xcconfig
                            BUNDLE_ID = com.company.app
                            API_BASE_URL = https://api.company.com
                            APP_NAME = MyApp
                            LOG_LEVEL = ERROR
                            ENABLE_ANALYTICS = YES

                            // 2. SWIFTUI CONFIG ACCESS
                            struct AppEnvironment {
                                static let bundleId = Bundle.main.bundleIdentifier ?? ""
                                static let apiBaseURL = URL(string: ProcessInfo.processInfo.environment["API_BASE_URL"] ?? "")
                                static let environment = ProcessInfo.processInfo.environment["ENVIRONMENT"] ?? "production"
                            }

                            // 3. XCODE BUILD PHASES
                            // Add script to inject environment variables:
                            if [ "${CONFIGURATION}" == "Debug-Dev" ]; then
                                API_URL="https://api-dev.company.com"
                            elif [ "${CONFIGURATION}" == "Debug-Staging" ]; then
                                API_URL="https://api-staging.company.com"
                            else
                                API_URL="https://api.company.com"
                            fi

                            echo "API_BASE_URL=$API_URL" > Config.xcconfig

                            // 4. FASTLANE ENVIRONMENT SETUP
                            lane :build_for_environment do |options|
                              environment = options[:environment] || "production"
                              
                              case environment
                              when "dev"
                                setup_dev_environment
                              when "staging"
                                setup_staging_environment
                              when "production"
                                setup_production_environment
                              end
                              
                              build_app(
                                configuration: "Release",
                                xcconfig: "Config/#{environment.capitalize}.xcconfig"
                              )
                            end

                            private_lane :setup_dev_environment do
                              ENV["API_BASE_URL"] = "https://api-dev.company.com"
                              ENV["LOG_LEVEL"] = "DEBUG"
                              ENV["BUNDLE_ID"] = "com.company.app.dev"
                            end

                            // 5. SECRETS MANAGEMENT BY ENVIRONMENT
                            # GitHub Secrets organized by environment
                            DEV_CERTIFICATES_P12
                            DEV_API_KEY
                            DEV_SLACK_WEBHOOK

                            STAGING_CERTIFICATES_P12
                            STAGING_API_KEY
                            STAGING_SLACK_WEBHOOK

                            PROD_CERTIFICATES_P12
                            PROD_API_KEY
                            PROD_SLACK_WEBHOOK

                            // 6. INFO.PLIST ENVIRONMENT-SPECIFIC
                            // Use xcconfig to manage Info.plist values
                            <dict>
                                <key>ApiBaseUrl</key>
                                <string>$(API_BASE_URL)</string>
                                <key>Environment</key>
                                <string>$(ENVIRONMENT_NAME)</string>
                                <key>AppName</key>
                                <string>$(APP_DISPLAY_NAME)</string>
                            </dict>

                            // 7. GITHUB ACTIONS WORKFLOW
                            jobs:
                              build-dev:
                                if: github.ref == 'refs/heads/develop'
                                env:
                                  ENVIRONMENT: dev
                                  API_BASE_URL: https://api-dev.company.com
                                  XCCONFIG_FILE: Config/Development.xcconfig
                                runs-on: macos-latest
                            
                            
                            
                            
                            
Q14: What is code signing and how do you handle it securely in CI/CD?
********************************************************
Answer:
                            Code Signing Explained:
                            ┌─────────────────────────────────────────┐
                            │ Apple's Code Signing Process            │
                            ├─────────────────────────────────────────┤
                            │ 1. Developer Certificate (created by you)
                            │    ├─ Public Key (given to Apple)
                            │    └─ Private Key (keep secret!)
                            │
                            │ 2. App ID (unique identifier)
                            │    ├─ Bundle Identifier: com.company.app
                            │    └─ Entitlements: Capabilities
                            │
                            │ 3. Provisioning Profile
                            │    ├─ Pairs certificate + app ID
                            │    ├─ Device UDIDs (for development)
                            │    └─ Signing Authority (Apple)
                            │
                            │ 4. Sign App
                            │    └─ Xcode signs app with private key
                            │
                            │ 5. Distribute
                            │    ├─ Users receive signed app
                            │    ├─ iOS verifies signature
                            │    └─ Installation allowed
                            └─────────────────────────────────────────┘

                            Secure CI/CD Approach:
                            



----------
Best Practice: Use Fastlane Match
Ruby
----------
                            # 1. SETUP MATCH (One-time)
                            cd MyApp
                            fastlane match init

                            # This creates:
                            # - Private GitHub repo for certificates
                            # - Encrypted certificates (AES)
                            # - Keychain profiles

                            # 2. IN FASTLANE
                            lane :setup_signing do
                              match(
                                type: "appstore",  # development, adhoc, enterprise, appstore
                                app_identifier: "com.company.app",
                                username: "your-apple-id@example.com",
                                team_id: "ABC123XYZ",
                                readonly: is_ci,  # Don't modify on CI
                                verbose: true
                              )
                            end

                            # 3. IN GITHUB ACTIONS
                            - name: Setup Code Signing
                              run: |
                                # Install fastlane
                                gem install fastlane
                                
                                # Decrypt and install certificates
                                fastlane match appstore \
                                  --readonly \
                                  --git_branch main
                              env:
                                MATCH_KEYCHAIN_PASSWORD: ${{ secrets.MATCH_PASSWORD }}
                                MATCH_GIT_PRIVATE_KEY: ${{ secrets.MATCH_DEPLOY_KEY }}

                            # 4. BUILD WITH SIGNING
                            build_app(
                              workspace: "MyApp.xcworkspace",
                              scheme: "MyApp",
                              export_method: "app-store",
                              signingStyle: "automatic",  # Uses matched certificates
                              provisioningProfileSpecifier: "match AppStore com.company.app",
                              codeSigningIdentity: "Apple Distribution"
                            )

                            # 5. CERTIFICATE ROTATION (Quarterly)
                            lane :rotate_certificates do
                              # Old certificates
                              match_delete(type: "appstore")
                              
                              # Create new certificates
                              match(type: "appstore", force: true)
                              
                              # Update in CI
                              sh("
                            
*/
