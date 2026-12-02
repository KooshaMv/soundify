package ir.soundify.app.soundify

import com.ryanheise.audioservice.AudioServiceFragmentActivity

/**
 * Main activity.
 *
 * - FragmentActivity: required by local_auth (fingerprint / face prompt).
 * - AudioService variant: lets just_audio_background keep one Flutter engine
 *   for the UI and the background playback service (notification controls).
 */
class MainActivity : AudioServiceFragmentActivity()
