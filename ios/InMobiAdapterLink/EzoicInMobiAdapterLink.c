#include "EzoicInMobiAdapterLink.h"

extern char ezoic_flutter_inmobi_class __asm("_OBJC_CLASS_$_GADMediationAdapterInMobi");

const void *EzoicFlutterInMobiAdapterClass(void) {
    return &ezoic_flutter_inmobi_class;
}
