class AppConstants {
  static const groqApiKey    = String.fromEnvironment('GROQ_API_KEY');
  static const googleMapsKey = String.fromEnvironment('GOOGLE_MAPS_KEY');
  static const groqModel     = 'llama-3.3-70b-versatile';
  static const groqApiUrl    = 'https://api.groq.com/openai/v1/chat/completions';
}
