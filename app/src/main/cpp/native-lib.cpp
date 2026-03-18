#include <jni.h>
#include <memory>
#include "AudioEngine.h"

static std::unique_ptr<AudioEngine> audioEngine;

extern "C" {

JNIEXPORT jboolean JNICALL
Java_com_theremin_app_AudioEngine_nativeStart(JNIEnv* env, jobject) {
    if (!audioEngine) {
        audioEngine = std::make_unique<AudioEngine>();
    }
    return audioEngine->start();
}

JNIEXPORT void JNICALL
Java_com_theremin_app_AudioEngine_nativeStop(JNIEnv* env, jobject) {
    if (audioEngine) {
        audioEngine->stop();
    }
}

JNIEXPORT void JNICALL
Java_com_theremin_app_AudioEngine_nativeSetFrequency(
    JNIEnv* env, jobject, jfloat frequency) {
    if (audioEngine) {
        audioEngine->setFrequency(frequency);
    }
}

JNIEXPORT void JNICALL
Java_com_theremin_app_AudioEngine_nativeSetVolume(
    JNIEnv* env, jobject, jfloat volume) {
    if (audioEngine) {
        audioEngine->setVolume(volume);
    }
}

JNIEXPORT void JNICALL
Java_com_theremin_app_AudioEngine_nativeSetFingerStates(
    JNIEnv* env, jobject, jboolean thumb, jboolean index, 
    jboolean middle, jboolean ring, jboolean pinky) {
    if (audioEngine) {
        audioEngine->setFingerStates(thumb, index, middle, ring, pinky);
    }
}

}
