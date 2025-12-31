<a id="readme-top"></a>

<!-- PROJECT LOGO -->
<br />
<div align="center">
  <h3 align="center">Lensify - AI Vision Assistant</h3>
  <p align="center">
    An intelligent Flutter application powered by AI and machine learning for image classification, voice interaction, and stock market analysis.
  </p>
</div>

<!-- TABLE OF CONTENTS -->
<details>
  <summary>Table of Contents</summary>
  <ol>
    <li>
      <a href="#about-the-project">About The Project</a>
      <ul>
        <li><a href="#built-with">Built With</a></li>
      </ul>
    </li>
    <li><a href="#architecture">Architecture</a></li>
    <li><a href="#screenshots">Screenshots</a></li>
    <li>
      <a href="#getting-started">Getting Started</a>
      <ul>
        <li><a href="#prerequisites">Prerequisites</a></li>
        <li><a href="#installation">Installation</a></li>
      </ul>
    </li>
    <li><a href="#contact">Contact</a></li>
  </ol>
</details>

<!-- ABOUT THE PROJECT -->

## About The Project

<a href="https://github.com/Hamza-Alali-0/BudgetPlanner">
    <img src="screens/About.jpeg" alt="Home Page" width="600">
</a>

Lensify is an intelligent mobile application built with Flutter that combines the power of artificial intelligence and machine learning to deliver cutting-edge features:

- **🍎 Fruit Classification**: Advanced image recognition using ANN (Artificial Neural Network) and CNN (Convolutional Neural Network) models to identify and classify various fruits with high accuracy.
- **🎤 Voice Assistant**: Powered by Google's Gemini AI, featuring speech-to-text and text-to-speech capabilities for natural voice interactions and intelligent responses.
- **📊 Stock Market Analysis**: Real-time stock data integration with AI-powered analysis using Yahoo Finance API and Gemini AI for market insights.
- **🔐 Authentication**: Secure user authentication and authorization using Firebase Authentication.
- **📱 Onboarding**: Smooth user onboarding experience with welcome screens.
- **📜 History Tracking**: Track and review classification history stored in Cloud Firestore.
- **👤 User Profiles**: Personalized user profiles with preference management.

### Built With

This project is built with the following technologies:

- [![Flutter][Flutter.com]][Flutter-url]
- [![Dart][Dart.com]][Dart-url]
- [![Firebase][Firebase.com]][Firebase-url]
- [![TensorFlow Lite][TFLite.com]][TFLite-url]
- [![Google AI][Gemini.com]][Gemini-url]

<!-- Reference-style links for images -->

[Flutter.com]: https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white
[Flutter-url]: https://flutter.dev/
[Dart.com]: https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white
[Dart-url]: https://dart.dev/
[Firebase.com]: https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black
[Firebase-url]: https://firebase.google.com/
[TFLite.com]: https://img.shields.io/badge/TensorFlow_Lite-FF6F00?style=for-the-badge&logo=tensorflow&logoColor=white
[TFLite-url]: https://www.tensorflow.org/lite
[Gemini.com]: https://img.shields.io/badge/Google_Gemini_AI-4285F4?style=for-the-badge&logo=google&logoColor=white
[Gemini-url]: https://deepmind.google/technologies/gemini/

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- ARCHITECTURE -->

## Architecture

The application follows a modern Flutter architecture with clean separation of concerns:

**Core Features:**

- `lib/main.dart` — Application entry point with Firebase initialization and routing
- `lib/authentication/` — User authentication screens (SignIn, SignUp)
- `lib/home/` — Home screen, navigation drawer, and profile management
- `lib/ANNCNN/` — Machine learning screens (ANN, CNN classification, history)
- `lib/vocalrecognition.dart` — Voice assistant with Gemini AI integration
- `lib/stock_screen.dart` — Stock market analysis with AI insights
- `lib/onboarding/` — Onboarding and welcome screens
- `lib/services/` — Business logic services (classification, history)
- `lib/models/` — Data models
- `lib/ui/` — Reusable UI components

**Machine Learning:**

- `assets/model/` — TensorFlow Lite models (ANN/CNN) and labels
- TFLite integration for on-device inference

**Backend Services:**

- Firebase Authentication for user management
- Cloud Firestore for data persistence
- Google Gemini AI API for intelligent responses
- Yahoo Finance API for stock market data

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- SCREENSHOTS -->

## Screenshots

Here are some screenshots of the project:

| Onboarding                    | Home Screen       | Fruit Classification                  |
| ----------------------------- | ----------------- | ------------------------------------- |
| ![onboarding][onboarding-img] | ![home][home-img] | ![classification][classification-img] |

| Voice Assistant     | Stock Analysis      | History                 |
| ------------------- | ------------------- | ----------------------- |
| ![voice][voice-img] | ![stock][stock-img] | ![history][history-img] |

[onboarding-img]: screens/drawer.jpeg
[home-img]: screens/About.jpeg
[classification-img]: screens/CNN.jpeg
[voice-img]: screens/vocal.jpeg
[stock-img]: screens/stock.jpeg
[history-img]: screens/historique.jpeg

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- GETTING STARTED -->

## Getting Started

To run the project locally, follow these steps for a minimal development setup.

### Prerequisites

- Flutter SDK (3.9.2 or higher)
- Dart SDK (3.9.2 or higher)
- Android Studio / Xcode (for mobile development)
- Firebase account with a configured project
- Google Gemini API key
- Git

### Installation

1. Clone the repository

```sh
git clone https://github.com/Hamza-Alali-0/Lensify.git
cd flutter
```

2. Install Flutter dependencies

```sh
cd flutter_application_1
flutter pub get
```

3. Configure Firebase

- Create a Firebase project at [Firebase Console](https://console.firebase.google.com/)
- Enable Firebase Authentication and Cloud Firestore
- Download `google-services.json` (Android) and place it in `android/app/`
- Download `GoogleService-Info.plist` (iOS) and place it in `ios/Runner/`
- Run Firebase CLI to configure: `flutterfire configure`

4. Configure API Keys

Create a `.env` file in the project root:

```env
GEMINI_API_KEY=your_gemini_api_key_here
```

5. Add ML Models

- Place your TensorFlow Lite models in `assets/model/ANN/` and `assets/model/CNN/`
- Ensure `labels.txt` is in `assets/model/`

6. Run the application

```sh
flutter run
```

For production build:

```sh
# Android
flutter build apk --release

# iOS
flutter build ios --release
```

<a id="contact"></a>

## Contact

Hamza Alali - [hamza.alali.dev@gmail.com](mailto:hamza.alali.dev@gmail.com)

Connect with me:

- <a href="https://dev.to/@hamzaalali0" target="_blank"><img src="https://img.shields.io/badge/dev.to-0A0A0A?style=for-the-badge&logo=dev.to&logoColor=white" alt="Dev.to"></a>
- <a href="https://www.linkedin.com/in/hamza--alali" target="_blank"><img src="https://img.shields.io/badge/LinkedIn-0077B5?style=for-the-badge&logo=linkedin&logoColor=white" alt="LinkedIn"></a>
- <a href="https://github.com/hamza-alali-0" target="_blank"><img src="https://img.shields.io/badge/GitHub-100000?style=for-the-badge&logo=github&logoColor=white" alt="GitHub"></a>
- <a href="https://www.instagram.com/alalihamza.0/" target="_blank"><img src="https://img.shields.io/badge/Instagram-E4405F?style=for-the-badge&logo=instagram&logoColor=white" alt="Instagram"></a>

Project Link: [https://github.com/Hamza-Alali-0/Lensify.git](https://github.com/Hamza-Alali-0/Lensify.git)

<p align="right">(<a href="#readme-top">back to top</a>)</p>
