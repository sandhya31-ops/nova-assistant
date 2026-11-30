# NOVA – Personal AI Assistant

NOVA is a personal AI voice assistant designed to make everyday interactions easier through voice commands and AI-powered conversations.

## Features

- Voice input using speech recognition
- Spoken responses using text-to-speech
- AI-powered conversations using Google's Gemini API
- Flutter-based Android application
- Node.js and Express backend
- Built-in responses for selected offline interactions

## Technologies Used

**Frontend**
- Flutter
- Dart
- `speech_to_text`
- `flutter_tts`
- `http`

**Backend**
- Node.js
- Express.js
- Google Gemini API

## Project Structure

- `lib/` – Flutter application source code
- `Backend/` – Node.js backend server
- `android/` – Android-specific configuration

## Setup

1. Install Flutter and Node.js.
2. Install Flutter dependencies:
   ```bash
   flutter pub get
   ```
3. Open the `Backend` directory:
   ```bash
   cd Backend
   npm install
   ```
4. Create a `.env` file in `Backend` and add your Gemini API key:
   ```env
   GEMINI_API_KEY=your_api_key_here
   ```
5. Start the backend:
   ```bash
   node server.js
   ```

Never upload your `.env` file or expose your API key publicly.

## Status

NOVA is under active development.