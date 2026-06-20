#include "CimbarDecoderBridge.h"

#include "cimb_translator/Config.h"
#include "encoder/Decoder.h"
#include "extractor/Corners.h"
#include "extractor/Deskewer.h"
#include "extractor/Extractor.h"
#include "extractor/Scanner.h"
#include "fountain/concurrent_fountain_decoder_sink.h"
#include "fountain/FountainInit.h"
#include "compression/zstd_decompressor.h"
#include "compression/zstd_header_check.h"
#include "util/File.h"
#include "concurrent/thread_pool.h"

#include <opencv2/opencv.hpp>
#include <atomic>
#include <fstream>
#include <map>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

namespace {

std::mutex resultMutex;
std::string lastResult;
std::string lastFilename;

void store_file_and_notify(const std::string& fallback_name, const std::vector<uint8_t>& data, const std::string& dataPath)
{
    // The fountain payload is a zstd stream prefixed with a small cimbar header that
    // carries the original filename. Mirror the Android decoder's decompress_on_store():
    // recover the real filename and decompress, instead of writing the raw compressed
    // blob under the fallback "<encode_id>.<file_size>" name (e.g. 111.935).
    std::string filename = cimbar::zstd_header_check::get_filename(data.data(), data.size());
    if (!filename.empty())
        filename = File::basename(filename);
    if (filename.empty())
        filename = fallback_name;

    std::string filePath = dataPath + "/" + filename;
    {
        cimbar::zstd_decompressor<std::ofstream> f(filePath, std::ios::binary);
        f.write((const char*)data.data(), data.size());
    }

    std::lock_guard<std::mutex> lock(resultMutex);
    lastResult = filePath;
    lastFilename = filename;
}

constexpr int SUPPORTED_MODES[] = {4, 66, 67, 68};

struct CimbarDecoder {
    Decoder dec;
    unsigned numThreads;
    turbo::thread_pool pool;
    std::map<int, std::shared_ptr<concurrent_fountain_decoder_sink>> sinks;
    std::string dataPath;
    int modeVal;
    std::atomic<int> detectedMode;
    std::atomic<bool> running;

    CimbarDecoder(const std::string& path, int mode,
                  std::function<std::string(const std::string&, const std::vector<uint8_t>&)> on_store)
        : dec(cimbar::Config::ecc_bytes(), cimbar::Config::color_bits())
        , numThreads(std::max<int>(((int)std::thread::hardware_concurrency()/2), 1))
        , pool(numThreads, 16)
        , dataPath(path)
        , modeVal(mode)
        , detectedMode(0)
        , running(true)
    {
        FountainInit::init();
        pool.start();

        for (int m : SUPPORTED_MODES) {
            sinks.emplace(m, std::make_shared<concurrent_fountain_decoder_sink>(
                fountain_chunk_size(m), on_store));
        }
    }

    concurrent_fountain_decoder_sink& get_sink(int mode) {
        auto it = sinks.find(mode);
        if (it != sinks.end())
            return *it->second;
        // Fallback: return mode 68 sink for unknown modes
        return *sinks[68];
    }

    static unsigned fountain_chunk_size(int mode_val) {
        return cimbar::Config::temp_conf(mode_val).fountain_chunk_size();
    }
};

int do_extract(const cv::Mat& mat, cv::Mat& img)
{
    // Scan at FULL resolution, exactly like the working Android decoder
    // (MultiThreadedDecoder::do_extract -> `Scanner scanner(mat);`).
    // The previous downscale-to-640 + INTER_AREA was shrinking and blurring the corner
    // anchors below the Scanner's 1:1:3:1:1 finder-pattern detection threshold, so
    // scan() returned 0 anchors on otherwise-clear frames.
    Scanner scanner(mat);
    std::vector<Anchor> anchors = scanner.scan();

    // Fallback: the fast path uses a global Otsu threshold, which fails when the camera
    // overexposes the screen and the code's black background/anchor rings get lifted to
    // gray (no true black -> no contrast). The adaptive (local-mean) threshold handles
    // that case. Only pay the extra cost when the fast path comes up short.
    if (anchors.size() < 4) {
        Scanner adaptiveScanner(mat, /*fast=*/false);
        std::vector<Anchor> adaptiveAnchors = adaptiveScanner.scan();
        if (adaptiveAnchors.size() > anchors.size())
            anchors = std::move(adaptiveAnchors);
    }

    if (anchors.size() < 4)
        return Extractor::FAILURE;

    Corners corners(anchors);
    cimbar::vec_xy imgSize = {cimbar::Config::image_size_x(), cimbar::Config::image_size_y()};
    Deskewer de(0, imgSize, cimbar::Config::anchor_size());
    img = de.deskew(mat, corners);  // deskew from original full-res frame

    if (!corners.is_granular_scale(imgSize))
        return Extractor::NEEDS_SHARPEN;
    return Extractor::SUCCESS;
}

} // namespace

extern "C" {

CimbarDecoderHandle cimbar_decoder_create(const char* data_path, int mode_val)
{
    std::string path(data_path);
    auto on_store = [path](const std::string& name, const std::vector<uint8_t>& data) -> std::string {
        store_file_and_notify(name, data, path);
        return name;
    };
    return new CimbarDecoder(path, mode_val, std::move(on_store));
}

void cimbar_decoder_destroy(CimbarDecoderHandle handle)
{
    auto* decoder = static_cast<CimbarDecoder*>(handle);
    decoder->running = false;
    decoder->pool.stop();
    delete decoder;
}

int cimbar_decoder_add_frame(
    CimbarDecoderHandle handle,
    const uint8_t* rgba_data,
    int width,
    int height,
    const char** out_filename)
{
    auto* decoder = static_cast<CimbarDecoder*>(handle);
    if (!decoder->running)
        return -1;

    // Return any previously completed file before clearing.
    // Use a function-static buffer so the c_str() pointer stays valid after
    // lastFilename is cleared — otherwise the caller receives a dangling ptr.
    static std::string s_pending_filename;
    int ret = 0;
    {
        std::lock_guard<std::mutex> lock(resultMutex);
        if (!lastResult.empty()) {
            s_pending_filename = lastFilename;  // copy before clearing
        } else {
            s_pending_filename.clear();
        }
        lastResult.clear();
        lastFilename.clear();
    }
    if (!s_pending_filename.empty() && out_filename) {
        *out_filename = s_pending_filename.c_str();
        ret = (int)s_pending_filename.size();
    }
    if (ret > 0)
        return ret;

    // Convert BGRA bytes (as delivered by iOS AVFoundation) to cv::Mat RGB for processing
    cv::Mat mat(height, width, CV_8UC4, const_cast<uint8_t*>(rgba_data));
    cv::Mat rgb;
    cv::cvtColor(mat, rgb, cv::COLOR_BGRA2RGB);

    int modeVal = decoder->modeVal;
    if (modeVal == 0) {
        static std::atomic<unsigned> callCount{0};
        unsigned c = callCount++;
        switch (c % 4) {
            case 1:  modeVal = 4;  break;
            case 2:  modeVal = 66; break;
            case 3:  modeVal = 67; break;
            default: modeVal = 68; break;
        }
    }

    // Submit decode work to thread pool
    cv::Mat rgbCopy = rgb.clone();
    bool submitted = decoder->pool.try_execute([decoder, rgbCopy, modeVal]() mutable {
        cimbar::Config::update(modeVal);
        cv::Mat img;
        int res = do_extract(rgbCopy, img);
        if (res == Extractor::FAILURE)
            return;

        bool shouldPreprocess = (res == Extractor::NEEDS_SHARPEN);
        int colorCorrection = (modeVal == 4) ? 1 : 2;
        auto& sink = decoder->get_sink(modeVal);
        unsigned decodeRes = decoder->dec.decode_fountain(img, sink, shouldPreprocess, colorCorrection);

        if (decodeRes && decoder->modeVal == 0)
            decoder->detectedMode = modeVal;
    });
    (void)submitted;

    return 0;
}

bool cimbar_decoder_set_mode(CimbarDecoderHandle handle, int mode_val)
{
    auto* decoder = static_cast<CimbarDecoder*>(handle);
    if (decoder->modeVal == mode_val)
        return true;
    if (mode_val == 0)
        decoder->detectedMode = 0;
    decoder->modeVal = mode_val;
    return true;
}

int cimbar_decoder_detected_mode(CimbarDecoderHandle handle)
{
    return static_cast<CimbarDecoder*>(handle)->detectedMode;
}

int cimbar_decoder_num_done(CimbarDecoderHandle handle)
{
    auto* decoder = static_cast<CimbarDecoder*>(handle);
    int total = 0;
    for (auto& [mode, sink] : decoder->sinks)
        total += sink->num_done();
    return total;
}

} // extern "C"
