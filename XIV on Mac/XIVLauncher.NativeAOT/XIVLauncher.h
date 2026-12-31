#include <stdbool.h>

void initXL(const char* appName, const char *storagePath, bool verboseLogging, const char *frontierURL, const char* betaKind, const char* betaKey);

const char *generateAcceptLanguage(int seed);

// region: 0 = global, 1 = Korea, 2 = China
void loadConfig(const char *acceptLanguage, const char *gamePath, const char *gameConfigPath, unsigned char clientLanguage, bool isEncryptArgs, bool isFt, unsigned char license, const char *patchPath, unsigned char patchAcquisitionMethod, long patchSpeedLimit, unsigned char dalamudLoadMethod, int dalamudLoadDelay, bool isAutoLogin, bool isHiDpi, unsigned char region);

void fakeLogin(void);

const char *tryLoginToGame(const char *username, const char *password, const char *otp, bool repair);

unsigned char getDalamudInstallState(void);

const char *startGame(const char *loginResult, bool dalamudOk);

// Korea only, called in this order. koreanSubmitOtp can be repeated after a failure
const char *koreanPrepareLogin(void);

const char *koreanLogin(const char *username, const char *password, const char *captchaCode);

const char *koreanSubmitOtp(const char *otp);

const char *koreanStartGame(bool dalamudOk);

const char *repairGame(const char *loginResult);

const char *queryRepairProgress(void);

int getExitCode(int pid);

const char *getUserAgent(void);

const char *getPatcherUserAgent(void);

const char *getBootPatches(void);

// Korea and China only
const char *getGamePatches(void);

const char *installPatch(const char *patch, const char *repo);

bool checkPatchValidity(const char *path, long patchLength, long hashBlockSize, const char *hashType, const char *hashes);

// Has to be called after loadConfig changed the region
void updateDalamud(const char* betaKind, const char* betaKey);
