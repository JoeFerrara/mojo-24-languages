from std.python import Python

comptime TMP_AUDIO = "/tmp/hello_tts.mp3"

def speak(language: String, voice: String, greeting: String, native_speakers: String) raises:
    var subprocess = Python.import_module("subprocess")
    print(language + ": " + greeting + " (" + native_speakers + " native speakers)")

    var gen = Python.list()
    gen.append("edge-tts")
    gen.append("--voice")
    gen.append(voice)
    gen.append("--text")
    gen.append(greeting)
    gen.append("--write-media")
    gen.append(TMP_AUDIO)
    subprocess.run(gen, check=True)

    var play = Python.list()
    play.append("afplay")
    play.append(TMP_AUDIO)
    subprocess.run(play, check=True)

def main() raises:
    speak("Mandarin  ", "zh-CN-XiaoxiaoNeural",  "你好世界",          "939,000,000")
    speak("Spanish   ", "es-ES-ElviraNeural",    "Hola Mundo",        "485,000,000")
    speak("English   ", "en-US-JennyNeural",     "Hello World",       "380,000,000")
    speak("Hindi     ", "hi-IN-SwaraNeural",     "नमस्ते दुनिया",          "345,000,000")
    speak("Arabic    ", "ar-SA-ZariyahNeural",   "مرحبا بالعالم",         "310,000,000")
    speak("Portuguese", "pt-BR-FranciscaNeural", "Olá Mundo",         "236,000,000")
    speak("Bengali   ", "bn-BD-NabanitaNeural",  "ওহে বিশ্ব",            "233,700,000")
    speak("Russian   ", "ru-RU-SvetlanaNeural",  "Привет мир",        "147,200,000")
    speak("Japanese  ", "ja-JP-NanamiNeural",    "こんにちは世界",       "123,200,000")
    speak("Vietnamese", "vi-VN-HoaiMyNeural",    "Chào thế giới",     "85,000,000")
    speak("Turkish   ", "tr-TR-EmelNeural",      "Merhaba Dünya",     "84,000,000")
    speak("Marathi   ", "mr-IN-AarohiNeural",    "नमस्कार जग",            "83,200,000")
    speak("Telugu    ", "te-IN-ShrutiNeural",    "హలో ప్రపంచం",         "83,000,000")
    speak("Korean    ", "ko-KR-SunHiNeural",     "안녕 세상",            "81,700,000")
    speak("French    ", "fr-FR-DeniseNeural",    "Bonjour le monde",  "80,800,000")
    speak("Tamil     ", "ta-IN-PallaviNeural",   "வணக்கம் உலகம்",         "78,600,000")
    speak("German    ", "de-DE-KatjaNeural",     "Hallo Welt",        "75,600,000")
    speak("Urdu      ", "ur-PK-UzmaNeural",      "ہیلو دنیا",             "70,600,000")
    speak("Javanese  ", "jv-ID-SitiNeural",      "Halo Donya",        "68,300,000")
    speak("Italian   ", "it-IT-ElsaNeural",      "Ciao Mondo",        "64,600,000")
    speak("Persian   ", "fa-IR-DilaraNeural",    "سلام دنیا",             "57,400,000")
    speak("Gujarati  ", "gu-IN-DhwaniNeural",    "નમસ્તે દુનિયા",            "57,100,000")
    speak("Indonesian", "id-ID-GadisNeural",     "Halo Dunia",        "43,600,000")
    speak("Polish    ", "pl-PL-ZofiaNeural",     "Witaj świecie",     "40,600,000")
