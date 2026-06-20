#pragma once

#ifdef __cplusplus
extern "C" {
#endif

#include <stdbool.h>
#include <stdint.h>

typedef void* CimbarDecoderHandle;

CimbarDecoderHandle cimbar_decoder_create(const char* data_path, int mode_val);
void cimbar_decoder_destroy(CimbarDecoderHandle handle);

// Returns 0 on failure, number of bytes decoded on success.
// Pass RGBA pixel data (width*height*4 bytes).
int cimbar_decoder_add_frame(
    CimbarDecoderHandle handle,
    const uint8_t* rgba_data,
    int width,
    int height,
    const char** out_filename
);

bool cimbar_decoder_set_mode(CimbarDecoderHandle handle, int mode_val);
int cimbar_decoder_detected_mode(CimbarDecoderHandle handle);
int cimbar_decoder_num_done(CimbarDecoderHandle handle);

#ifdef __cplusplus
}
#endif
