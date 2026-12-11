// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility that Flutter provides. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

// import 'package:bsteele_music_flutter/screens/improv.dart';
import 'package:bsteele_music_flutter/screens/improv.dart';
import 'package:bsteele_music_lib/app_logger.dart';
import 'package:bsteele_music_lib/songs/chord.dart';
import 'package:bsteele_music_lib/songs/chord_component.dart';
import 'package:bsteele_music_lib/songs/key.dart';
import 'package:bsteele_music_lib/songs/measure.dart';
import 'package:bsteele_music_lib/songs/mode.dart';
import 'package:bsteele_music_lib/songs/music_constants.dart';
import 'package:bsteele_music_lib/songs/phrase.dart';
import 'package:bsteele_music_lib/songs/scale_chord.dart';
import 'package:bsteele_music_lib/songs/scale_note.dart';
import 'package:bsteele_music_lib/util/util.dart';
import 'package:bsteele_music_lib/songs/key.dart' as musical_key;
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';

void main() async {
  Logger.level = Level.info;

  test('improv test', () {
    logger.i('improv test:');

    for (MajorKey majorKey in MajorKey.values) {
      logger.i('');
      MinorKey minorKey = majorKey.minorKey;
      logger.i('majorKey: ${majorKey.toString().padRight(2)} / $minorKey');
      for (Mode mode in Mode.values) {
        logger.i(
          '  mode: ${Util.firstToUpper(mode.name)}, ${mode.isMajor ? 'major' : 'minor'}'
          ', halfStep: ${mode.halfStep}',
        );
        mode.chordComponents;
        for (ChordComponent component in mode.chordComponents) {
          final halfSteps =
              (mode.halfStep + component.halfSteps) %
              MusicConstants.halfStepsPerOctave;
          logger.i(
            '     ${majorKey.getKeyScaleNoteByHalfStep(halfSteps).toString().padLeft(2)}'
            ' ${component.toString().padLeft(2)}',
            // ', halfSteps: $halfSteps',
          );
        }
      }
    }
  });

  test('improv Diatonic.parse', () {
    for (final mode in Mode.values) {
      for (final progString in modeProgressions[mode]!) {
        logger.i('"$progString"');
        List<Diatonic> progression = Diatonic.parse(progString);
        String parsed;
        {
          StringBuffer sb = StringBuffer();
          for (Diatonic diatonic in progression) {
            if (sb.isNotEmpty) sb.write(' ');
            sb.write(diatonic.label);
          }
          parsed = sb.toString();
        }
        logger.i('   parsed: "$parsed"');
        assert(progString == parsed);
      }
    }
  });

  test('improv guess', () {
    for (final MajorKey majorKey in MajorKey.values) {
      for (final mode in Mode.values) {
        for (final progString in modeProgressions[mode]!) {
          List<Diatonic> progression = Diatonic.parse(progString);

          for (final Mode mode in Mode.values) {
            String progChordString = progressionToString(majorKey, mode, progression);

            logger.i('');
            logger.i(
              '$majorKey ${mode.name} ${mode.isMajor ? 'major' : 'minor'}: '
                  '${progression.map((e) => e.label)}:'
                  '  "$progChordString"',
            );
            ProgressionGuessResult result = guessProgression(progChordString);
            logger.i(result.toString());
            expect(result.majorKey, majorKey);
            expect(result.mode, mode);
            expect(progressionToString(majorKey, mode, result.progression).toString(), progChordString);
          }
        }
      }
    }
  });

  test('chord type check', () {
    MajorKey key = .C;
    Mode mode = .ionian;
    logger.i('key: $key, mode: $mode, chords: ${mode.chordComponents}');
  });

  test('DiatonicOrMeasure parse', () {
    List<DiatonicOrMeasure> result = DiatonicOrMeasure.parse(
      musical_key.MajorKey.C,
      Mode.ionian,
      'vi',
    );
    logger.i(result.toString());

    expect(
      DiatonicOrMeasure.parse(
        musical_key.MajorKey.C,
        Mode.ionian,
        'vi',
      ).toString(),
      '[VI]',
    );
    expect(
      DiatonicOrMeasure.parse(
        musical_key.MajorKey.C,
        Mode.ionian,
        'A',
      ).toString(),
      '[A]',
    );
    expect(
      DiatonicOrMeasure.parse(
        musical_key.MajorKey.C,
        Mode.ionian,
        'vi GAdim',
      ).toString(),
      '[VI, GAdim]',
    );
    expect(
      DiatonicOrMeasure.parse(
        musical_key.MajorKey.C,
        Mode.mixolydian,
        'I ii iii IV V VI vii',
      ).toString(),
      '[I, ii, iii, IV, V, VI, vii]',
    );

    //  expect failure
    try {
      DiatonicOrMeasure.parse(musical_key.MajorKey.C, Mode.mixolydian, 'viii');
      assert(false);
    } catch (e) {
      logger.i('error expected: ${e}');
    }
  });
}

String progressionToString(
  MajorKey majorKey,
  Mode mode,
  List<Diatonic> progression,
) {
  StringBuffer sb = StringBuffer();
  for (Diatonic diatonic in progression) {
    if (sb.isNotEmpty) sb.write(' ');
    sb.write(getModeTriad(majorKey, mode, diatonic.scaleOffset).toString());
  }
  return sb.toString();
}

class ProgressionGuessResult {
  const ProgressionGuessResult(
    this.majorKey,
    this.mode,
    this.progression,
    this.progChordString,
  );

  @override
  String toString() {
    return '$majorKey, ${mode.name}  ${mode.isMajor ? 'major' : 'minor'}: $progression:  "$progChordString"';
  }

  final MajorKey majorKey;
  final Mode mode;
  final List<Diatonic> progression;
  final String progChordString;
}

ProgressionGuessResult guessProgression(
  String progChordString, {
  int beatsPerBar = 4,
}) {
  //  find the scale notes used and their count
  Phrase phrase = Phrase.parseString(progChordString, 0, beatsPerBar, null);

  logger.i('guessProgression: "$progChordString"  => $phrase');

  List<Chord> chords = [];
  Map<int, int> scaleNotes = {};
  for (final Measure m in phrase.measures) {
    for (final chord in m.chords) {
      // chord.slashScaleNote;
      for (final pitch in chord.pianoChordPitches()) {
        final int halfStep = pitch.scaleNote.halfStep;
        scaleNotes[halfStep] = (scaleNotes[halfStep] ?? 0) + 1;
      }
      chords.add(chord);
    }
  }
  logger.i('  "$progChordString"  => $chords: ${scaleNotes}');

  int bestScore = 0;
  ProgressionGuessResult? bestResult;
  for (final MajorKey majorKey in MajorKey.values) {
    for (final Mode mode in Mode.values) {
      int score = 0;
      for (int note = 0; note < MusicConstants.notesPerScale; note++) {
        ScaleNote scaleNote = getModeScaleNote(majorKey, mode, note);

        // logger.i('   $scaleNote:  ${scaleNote.halfStep}  ${scaleNotes[scaleNote.halfStep]}');
        score += (scaleNotes[scaleNote.halfStep] ?? 0);
        // logger.i('   $scaleNote:  $score');
      }
      if (score > bestScore) {
        bestScore = score;
        bestResult = ProgressionGuessResult(
          majorKey,
          mode,
          [],
          progChordString,
        );
        // logger.i('   bestScore:  $bestScore  at  $bestResult');
      }
    }
  }
  if (bestResult != null) {
    // logger.i('bestResult:  $bestScore  at  $bestResult');
    List<Diatonic> diatonics = (bestResult.mode.isMajor
        ? majorDiatonics
        : minorDiatonics);
    List<Diatonic> progression = [];
    for (final Measure m in phrase.measures) {
      for (final chord in m.chords) {
        for (int note = 0; note < MusicConstants.notesPerScale; note++) {
          ScaleChord scaleChord = getModeTriad(
            bestResult.majorKey,
            bestResult.mode,
            note,
          );
          // logger.i('          ${scaleChord.scaleNote} ${scaleChord.scaleNote.halfStep}'
          //     ' vs ${chord.scaleChord.scaleNote} ${chord.scaleChord.scaleNote.halfStep}');
          if (scaleChord.scaleNote.halfStep ==
              chord.scaleChord.scaleNote.halfStep) {
            // logger.i('      ${note + 1} $scaleChord');
            progression.add(diatonics[note]);
          }
        }
      }
    }
    return ProgressionGuessResult(
      MajorKey.C,
      Mode.ionian,
      progression,
      progChordString,
    );
  }

  return ProgressionGuessResult(MajorKey.C, Mode.ionian, [], progChordString);
}
