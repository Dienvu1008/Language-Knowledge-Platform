/// Build-time tools for language packs: the splitter that turns a full
/// release into packs, and the lossless check (language-packs Requirement 2).
/// Apps do not need this library; the import pipeline's `split_release` CLI
/// wraps it.
library;

export 'src/pack/audio_pack.dart'
    show AudioPackClip, writeAudioPack, createAudioClipTable;
export 'src/pack/media_pack.dart'
    show MediaPackArtwork, MediaPackLink, writeMediaPack, createMediaTables;
export 'src/pack/pack_source.dart'
    show
        SqlRows,
        sqliteRows,
        packSourceTable,
        createPackSourceTable,
        writePackSources,
        readPackSources,
        contentSources,
        fallbackPackSources,
        manifestSources,
        mergeDataSources;
export 'src/pack/pack_splitter.dart'
    show
        SplitConfig,
        SplitPack,
        SplitResult,
        ReferenceViolation,
        splitRelease,
        compareSplit,
        unreferencedSourceRecords,
        splitTables,
        packFileName,
        compactAttributions,
        resolvedAttributionSql;
