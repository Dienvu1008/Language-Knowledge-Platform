/// Test fixtures for apps built on the SDK: sample and random releases and
/// the pack splitter, so an app's tests can open a real Pack_Set without
/// depending on the data packages. Not for production use.
library;

export 'package:lexicon_data/pack_testing.dart'
    show
        writeSampleRelease,
        writeRandomRelease,
        writeGermanSampleRelease,
        writeChineseSampleRelease,
        writeRandomChineseRelease,
        ChineseWord,
        Sample,
        GermanSample,
        ChineseSample,
        RandomRelease;
export 'package:lexicon_data/pack_tools.dart'
    show
        splitRelease,
        SplitConfig,
        SplitResult,
        SplitPack,
        writeAudioPack,
        AudioPackClip,
        writeMediaPack,
        MediaPackArtwork,
        MediaPackLink;
