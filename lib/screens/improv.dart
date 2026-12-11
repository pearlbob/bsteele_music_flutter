import 'package:bsteele_music_flutter/app/app_theme.dart';
import 'package:bsteele_music_lib/app_logger.dart';
import 'package:bsteele_music_lib/grid.dart';
import 'package:bsteele_music_lib/songs/chord.dart';
import 'package:bsteele_music_lib/songs/chord_component.dart';
import 'package:bsteele_music_lib/songs/key.dart' as musical_key;
import 'package:bsteele_music_lib/songs/measure.dart';
import 'package:bsteele_music_lib/songs/mode.dart';
import 'package:bsteele_music_lib/songs/music_constants.dart';
import 'package:bsteele_music_lib/songs/phrase.dart';
import 'package:bsteele_music_lib/songs/scale_chord.dart';
import 'package:bsteele_music_lib/songs/scale_note.dart';
import 'package:bsteele_music_lib/songs/song_base.dart';
import 'package:bsteele_music_lib/util/util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:logger/logger.dart';

import '../app/app.dart';

const Level _logTextEntry = Level.debug;
const Level _logNotes = Level.debug;
const Level _logProgression = Level.debug;

const Map<Mode, List<String>> modeProgressions = {
  .ionian: ['I IV V I', 'I V vi IV', 'I vi IV V', 'ii V I', 'V vi'],
  .dorian: ['i III IV', 'i IV', 'i IV v i', 'i v IV VII', 'i VII', 'i VII IV'],
  .phrygian: [
    'i II',
    'i II i',
    'i II i vii',
    'i II III i',
    'i II III II',
    'i iv II i',
    'i iv III II',
  ],
  .lydian: [
    'I II',
    'I II I vi',
    'I II I V',
    'I II vii',
    'I II vi V',
    'I V vi iv',
    'I V vii II',
    'I vi iv V',
  ],
  .mixolydian: [
    'I IV v I',
    'I VII',
    'I VII IV I',
    'I VII IV v',
    'I v ii IV',
    'I ii VII',
  ],
  .aeolian: [
    'i iv VI VII',
    'i iv VII III',
    'i v',
    'i VI III VII',
    'i VI VII',
    'i VII VI v',
    'i VII VI VII',
  ],
  .locrian: [
    'i II',
    'i II iii iv',
    'i II iv i',
    'i II vii i',
    'i iii iv VI',
    'i iii VI vii',
    'i V II vii',
    'i VI V II',
    'i vii VI V',
    'iv II i',
  ],
};

const _fixme =
    ' cant enter chords,'
    ' guess key and mode from chords,'
    ' change of key or mode should be refreshed,';

Phrase _improvPhrase = Phrase([], 0);

Mode _selectedMode = Mode.mixolydian;
musical_key.MajorKey _selectedKey = musical_key.MajorKey.C;
String? _selectedProgression = 'I IV v I';
const double _defaultChordFontSize = 18;
int _beatsPerBar = 4;
const double _rowHeight = 50;
const double _measureWidth = 150;
List<Chord?> _chordCols = [];
Grid<ScaleNote> _scaleNoteGrid = Grid();
String _lastEntry = 'C F Gm C';

final List<Color> _scaleNoteColors = [
  Color.fromARGB(255, 255, 99, 0), //  A
  Color.fromARGB(255, 242, 178, 4), //  A#
  Color.fromARGB(255, 166, 225, 3), //  B
  Color.fromARGB(240, 0, 255, 13), // C
  Color.fromARGB(255, 0, 255, 232), //  C#
  Color.fromARGB(255, 20, 200, 255), //  D
  Color.fromARGB(255, 20, 100, 255), //  D#
  Color.fromARGB(255, 147, 90, 255), //  E
  Color.fromARGB(255, 186, 30, 200), //  F
  Color.fromARGB(255, 210, 50, 105), //  F#
  Color.fromARGB(255, 240, 30, 50), //  G
  Color.fromARGB(255, 255, 40, 0), //  G#
];

TextStyle _chordTextStyle = generateAppTextStyle(
  fontSize: 1.5 * _defaultChordFontSize,
  color: Colors.black87,
);

class ProgressionGuessResult {
  const ProgressionGuessResult(
    this.majorKey,
    this.mode,
    this.progression,
    this.progChordString,
  );

  static ProgressionGuessResult guessProgression(
    String progChordString, {
    int beatsPerBar = 4,
  }) {
    const Map<Mode, int> modePriority = {
      .ionian: 7,
      .dorian: 4,
      .phrygian: 3,
      .lydian: 2,
      .mixolydian: 6,
      .aeolian: 5,
      .locrian: 1,
    };

    const Map<Diatonic, int> diatonicPriority = {
      .major_I: 14,
      .mm_ii: 1,
      .major_iii: 3,
      .major_IV: 12,
      .major_V: 13,
      .mm_VI: 5,
      .major_vii: 2,
      .minor_i: 13,
      .minor_II: 4,
      .minor_III: 3,
      .minor_iv: 10,
      .minor_v: 11,
      .mm_vi: 4,
      .minor_VII: 3,
    };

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
    for (final musical_key.MajorKey majorKey in musical_key.MajorKey.values) {
      for (final Mode mode in Mode.values) {
        //  score based on note match
        int score = 0;
        for (int note = 0; note < MusicConstants.notesPerScale; note++) {
          ScaleNote scaleNote = getModeScaleNote(majorKey, mode, note);
          score += (scaleNotes[scaleNote.halfStep] ?? 0);
        }

        //  add the score for the progression
        ProgressionGuessResult result;
        {
          // logger.i('bestResult:  $bestScore  at  $bestResult');
          List<Diatonic> diatonics = (mode.isMajor
              ? majorDiatonics
              : minorDiatonics);
          List<Diatonic> progression = [];
          for (final Measure m in phrase.measures) {
            for (final chord in m.chords) {
              for (int note = 0; note < MusicConstants.notesPerScale; note++) {
                ScaleChord scaleChord = getModeTriad(majorKey, mode, note);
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
          result = ProgressionGuessResult(
            majorKey,
            mode,
            progression,
            progressionToString(majorKey, mode, progression),
          );

          for (Diatonic diatonic in progression) {
            score += diatonicPriority[diatonic]!;
          }
        }

        if (
        //  there is a score
        score > 0 &&
            ( //  use the better score
            score > bestScore ||
                ( //  choose by mode priority on a match
                score == bestScore &&
                    modePriority[mode]! > modePriority[bestResult!.mode]!))) {
          bestScore = score;
          bestResult = result;
        }
      }
    }
    if (bestResult != null) {
      return bestResult;
      //   // logger.i('bestResult:  $bestScore  at  $bestResult');
      //   List<Diatonic> diatonics = (bestResult.mode.isMajor
      //       ? majorDiatonics
      //       : minorDiatonics);
      //   List<Diatonic> progression = [];
      //   for (final Measure m in phrase.measures) {
      //     for (final chord in m.chords) {
      //       for (int note = 0; note < MusicConstants.notesPerScale; note++) {
      //         ScaleChord scaleChord = getModeTriad(
      //           bestResult.majorKey,
      //           bestResult.mode,
      //           note,
      //         );
      //         // logger.i('          ${scaleChord.scaleNote} ${scaleChord.scaleNote.halfStep}'
      //         //     ' vs ${chord.scaleChord.scaleNote} ${chord.scaleChord.scaleNote.halfStep}');
      //         if (scaleChord.scaleNote.halfStep ==
      //             chord.scaleChord.scaleNote.halfStep) {
      //           // logger.i('      ${note + 1} $scaleChord');
      //           progression.add(diatonics[note]);
      //         }
      //       }
      //     }
      //   }
      //   return ProgressionGuessResult(
      //     bestResult.majorKey,
      //     bestResult.mode,
      //     progression,
      //     progChordString,
      //   );
    }

    return ProgressionGuessResult(
      musical_key.MajorKey.C,
      Mode.ionian,
      [],
      progChordString,
    );
  }

  @override
  String toString() {
    return '$majorKey, ${mode.name}  ${mode.isMajor ? 'major' : 'minor'}: $progression:  "$progChordString"';
  }

  final musical_key.MajorKey majorKey;
  final Mode mode;
  final List<Diatonic> progression;
  final String progChordString;
}

String progressionToString(
  musical_key.MajorKey majorKey,
  Mode mode,
  List<Diatonic> progression,
) {
  StringBuffer sb = StringBuffer();
  for (Diatonic diatonic in progression) {
    if (sb.isNotEmpty) sb.write(' ');
    sb.write(
      getModeTriad(majorKey, mode, diatonic.scaleOffset).asFlat().toString(),
    );
  }
  return sb.toString();
}

///   screen to facilitate an improv session
class Improv extends StatefulWidget {
  Improv({super.key});

  @override
  ImprovState createState() => ImprovState();

  static const String routeName = 'improv';
}

class ImprovState extends State<Improv> {
  @override
  void initState() {
    super.initState();

    improvEntryController.text = _lastEntry;
    _computeSelectedProgression();
    progEntryController.text = _selectedProgression ?? '';
  }

  @override
  void dispose() {
    focusNode.dispose();
    super.dispose();
    logger.d('edit dispose()');
  }

  @override
  Widget build(BuildContext context) {
    AppWidgetHelper appWidgetHelper = AppWidgetHelper(context);
    app.screenInfo.refresh(context);

    //  adjust to screen size
    chordFontSize = _defaultChordFontSize;

    var theme = Theme.of(context);

    _computePentatonics();

    _keyDropDownMenuList = [];
    {
      const int steps = MusicConstants.halfStepsPerOctave;
      const int halfOctave = steps ~/ 2;

      List<musical_key.MajorKey?> rolledKeyList = List.generate(steps, (i) {
        return null;
      });

      {
        List<musical_key.MajorKey> list =
            musical_key.MajorKey.keysByHalfStepFrom(_selectedKey); //temp loc
        for (int i = 0; i <= halfOctave; i++) {
          rolledKeyList[i] = list[halfOctave - i];
        }
        for (int i = halfOctave + 1; i < steps; i++) {
          rolledKeyList[i] = list[steps - i + halfOctave];
        }
      }

      for (int i = 0; i < steps; i++) {
        musical_key.MajorKey value = rolledKeyList[i] ?? _selectedKey;

        //logger.log(_logMusicKey, 'key value: $value');

        int relativeOffset = halfOctave - i;
        String valueString =
            '${value.toStringAsFlat().padRight(2)}  ${value.minorKey}';
        String offsetString = '';
        if (relativeOffset > 0) {
          offsetString = '+${relativeOffset.toString()}';
        } else if (relativeOffset < 0) {
          offsetString = relativeOffset.toString();
        }

        _keyDropDownMenuList.add(
          appDropdownMenuItem<musical_key.MajorKey>(
            value: value,
            child: AppWrap(
              children: [
                SizedBox(
                  width:
                      8 * _defaultChordFontSize, //  max width of chars expected
                  child: Text(
                    valueString,
                    style: _chordTextStyle,
                    softWrap: false,
                    textAlign: TextAlign.left,
                  ),
                ),
                SizedBox(
                  width:
                      5 * _defaultChordFontSize, //  max width of chars expected
                  child: Text(
                    offsetString,
                    style: _chordTextStyle,
                    softWrap: false,
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    List<DropdownMenuItem<String>> _progressionDropDownMenuList = [];
    {
      for (String progression in modeProgressions[_selectedMode]!) {
        _progressionDropDownMenuList.add(
          appDropdownMenuItem<String>(
            value: progression,
            child: AppWrap(
              children: [
                SizedBox(
                  width:
                      8 * _defaultChordFontSize, //  max width of chars expected
                  child: Text(
                    progression,
                    style: _chordTextStyle,
                    softWrap: false,
                    textAlign: TextAlign.left,
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: appWidgetHelper.appBar(
        title: 'Improv',
        leading: appWidgetHelper.back(
          onPressed: () {
            app.clearMessage();
          },
        ),
      ),
      body:
          //  deal with keyboard strokes flutter is not usually handling
          //  note that return (i.e. enter) is not a keyboard event!
          KeyboardListener(
            focusNode: FocusNode(),
            child: Column(
              children: [
                AppWrapFullWidth(
                  alignment: WrapAlignment.start,
                  spacing: 2,
                  children: <Widget>[
                    //  key change
                    AppWrap(
                      children: [
                        const AppSpace(),
                        // Text('Key: ', style: _chordTextStyle, softWrap: false),
                        appDropdownButton<musical_key.MajorKey>(
                          _keyDropDownMenuList,
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _selectedKey = value;
                                _computeSelectedProgression();
                              });
                            }
                          },
                          value: _selectedKey,
                          style: _chordTextStyle,
                          // iconSize: lookupIconSize(),
                          // itemHeight: max(headerTextStyle.fontSize ?? kMinInteractiveDimension,
                          //     kMinInteractiveDimension),
                        ),
                        // if (app.isScreenBig) const AppSpace(),
                        // if (app.isScreenBig)
                        //   AppTooltip(
                        //     message: 'Move the key one half step up.',
                        //     child: appIconWithLabelButton(
                        //       icon: appIcon(Icons.arrow_upward),
                        //       onPressed: () {
                        //         setState(() {
                        //           _selectedKey = _selectedKey.nextKeyByHalfStep();
                        //         });
                        //       },
                        //     ),
                        //   ),
                        // if (app.isScreenBig) const AppSpace(space: 5),
                        // if (app.isScreenBig)
                        //   AppTooltip(
                        //     message: 'Move the key one half step down.',
                        //     child: appIconWithLabelButton(
                        //       icon: appIcon(Icons.arrow_downward),
                        //       onPressed: () {
                        //         setState(() {
                        //           _selectedKey = _selectedKey.nextKeyByHalfStep();
                        //         });
                        //       },
                        //     ),
                        //   ),
                      ],
                    ),
                    const AppSpace(),
                    AppWrap(
                      children: [
                        // Text('Mode: ', style: _chordTextStyle),
                        DropdownButton<Mode>(
                          items: Mode.values.map((Mode value) {
                            return DropdownMenuItem<Mode>(
                              key: ValueKey('mode${value.halfStep}'),
                              value: value,
                              child: Text(
                                '${Util.firstToUpper(value.name)}'
                                '   ${value.isMajor ? 'major' : 'minor'}',
                                style: _chordTextStyle,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _selectedMode = value;
                                _selectedProgression = null;
                                _computeSelectedProgression();
                              });
                            }
                          },
                          value: _selectedMode,
                          style: generateAppTextStyle(
                            color: Colors.black,
                            textBaseline: TextBaseline.ideographic,
                          ),
                          itemHeight: null,
                        ),
                      ],
                    ),
                    const AppSpace(),
                    // Text('Progressions:', style: _chordTextStyle),
                    appDropdownButton<String>(
                      _progressionDropDownMenuList,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedProgression = value;
                            progEntryController.text = value;
                            _computeSelectedProgression();
                          });
                        }
                      },
                      value: _selectedProgression,
                      style: _chordTextStyle,
                    ),
                    const AppSpace(),
                    Text('Prog:', style: _chordTextStyle),
                    const AppSpace(),
                    AppTextField(
                      controller: progEntryController,
                      focusNode: progEntryFocusNode,
                      minLines: 1,
                      maxLines: 1,
                      fontSize: 1.5 * _defaultChordFontSize,
                      fontWeight: .normal,
                      width: MediaQuery.of(context).size.width * 0.12,
                      border: .none,
                      onSubmitted: (value) {
                        setState(() {
                          try {
                            List<DiatonicOrMeasure> diatonicOrMeasures =
                                DiatonicOrMeasure.parse(
                                  _selectedKey,
                                  _selectedMode,
                                  progEntryController.text,
                                );

                            //  prep parsable measures
                            StringBuffer sb = StringBuffer();
                            for (DiatonicOrMeasure dm in diatonicOrMeasures) {
                              if (sb.isNotEmpty) sb.write(' ');
                              if (dm.isDiatonic) {
                                final ScaleChord scaleChord = getModeTriad(
                                  _selectedKey,
                                  _selectedMode,
                                  dm.diatonic!.scaleOffset,
                                );
                                sb.write(scaleChord.asFlat().toMarkup());
                              } else {
                                sb.write(dm.measure!.toMarkup());
                              }
                            }
                            String parsable = sb.toString().trim();
                            logger.i('parsable: $parsable');
                            improvEntryController.text = parsable;

                            setState(() {
                              checkSong();
                              FocusScope.of(context)
                                  .requestFocus(improvEntryFocusNode);
                            });
                          } catch (e) {}

                          FocusScope.of(context)
                              .requestFocus(progEntryFocusNode);
                        });
                      },
                    ),
                    //  prog clear
                    appIconButton(
                      icon: const Icon(Icons.clear),
                      iconSize: 1.25 * chordFontSize,
                      onPressed: (() {
                        app.clearMessage();
                        setState(() {
                          FocusScope.of(context)
                              .requestFocus(progEntryFocusNode);
                        });
                      }),
                    ),

                    const AppSpace(),
                    Text('Measures:', style: _chordTextStyle),
                    const AppSpace(),
                    Container(
                      // alignment: .topLeft,
                      padding: const EdgeInsets.all(16.0),
                      color: theme.colorScheme.surface,
                      child: AppTextField(
                        controller: improvEntryController,
                        focusNode: improvEntryFocusNode,
                        minLines: 1,
                        maxLines: 1,
                        fontSize: 1.5 * _defaultChordFontSize,
                        fontWeight: .normal,
                        width: MediaQuery.of(context).size.width * 0.16,
                        border: .none,
                        onSubmitted: (value) {
                          setState(() {
                            checkSong();
                            FocusScope.of(context)
                                .requestFocus(improvEntryFocusNode);
                          });
                        },
                      ),
                    ),
                    //  measures clear
                    appIconButton(
                      icon: const Icon(Icons.clear),
                      iconSize: 1.25 * chordFontSize,
                      onPressed: (() {
                        improvEntryController.clear();
                        app.clearMessage();
                        setState(() {
                          FocusScope.of(context)
                              .requestFocus(improvEntryFocusNode);
                          //_lastSelectedSong = null;
                        });
                      }),
                    ),
                    app.messageTextWidget(),
                  ],
                ),
                const AppSpace(),
                Center(
                  child: CustomPaint(
                    size: Size(
                      double.infinity,
                      16 * _rowHeight,
                    ), // Specify the canvas boundaries
                    painter: ImprovPainter(),
                  ),
                ),
                const AppSpace(),
                Text(
                  'Chord notes are not necessarily in chord order!',
                  style: _chordTextStyle,
                ),
              ],
            ),
          ),
    );
  }

  void _computeSelectedProgression() {
    if (_selectedProgression == null) return;
    List<Diatonic> progression = [];
    try {
      progression = Diatonic.parse(_selectedProgression!);
    } catch (e) {
      logger.i('Diatonic.parse error: $e');
      return;
    }

    if (progression.isEmpty) return;

    logger.log(
      _logProgression,
      'key: $_selectedKey, '
      'progression: $_selectedProgression: ${progression.map((e) => e.halfStep)}'
      ', mode:  $_selectedMode',
    );
    logger.log(
      _logProgression,
      '     mode: ${_selectedMode.chordComponents.map((e) => e.halfSteps)}',
    );
    logger.log(
      _logProgression,
      '     majorDiatonics: ${majorDiatonics.map((e) => e.halfStep)}',
    );
    logger.log(
      _logProgression,
      '     progression: ${progression.map((e) => e.halfStep % MusicConstants.halfStepsPerOctave)}',
    );
    logger.log(
      _logProgression,
      '     chords: ${progression.map((e) => _selectedKey.getKeyScaleNoteByHalfStep(e.halfStep))}',
    );
    StringBuffer sb = StringBuffer();
    for (Diatonic diatonic in progression) {
      if (sb.isNotEmpty) sb.write(' ');

      sb.write(
        getModeTriad(
          _selectedKey,
          _selectedMode,
          diatonic.scaleOffset,
        ).asFlat().toMarkup(),
      );
    }
    if (sb.isNotEmpty) {
      improvEntryController.text = sb.toString();
      checkSong();
    }
  }

  void _computePentatonics() {
    _chordCols.clear();

    if (!isValidSong) {
      return;
    }

    for (Measure measure in _improvPhrase.measures) {
      if (_chordCols.isNotEmpty) {
        _chordCols.add(null);
      }
      for (Chord chord in measure.chords) {
        chord = Chord(
          chord.scaleChord.asFlat(),
          chord.beats,
          chord.beatsPerBar,
          chord.slashScaleNote,
          chord.anticipationOrDelay,
          chord.implicitBeats,
        );
        _chordCols.add(chord);
      }
    }
    logger.log(_logNotes, '_chordCols: $_chordCols');

    _scaleNoteGrid = Grid();

    for (int c = 0; c < _chordCols.length; c++) {
      final Chord? chord = _chordCols[c];
      if (chord == null) {
        continue;
      }

      for (ScaleNote scaleNote in chord.scaleChord.chordNotes(_selectedKey)) {
        int r =
            (MusicConstants.halfStepsPerOctave +
                scaleNote.halfStep -
                _selectedKey.halfStep) %
            MusicConstants.halfStepsPerOctave;
        // logger.log(_logNotes, '     $r: scaleNote: $scaleNote');
        _scaleNoteGrid.set(r, c, scaleNote.asFlat());
      }
    }
    logger.log(_logNotes, '_scaleNoteGrid: $_scaleNoteGrid');
  }

  bool checkSong() {
    try {
      logger.log(_logTextEntry, 'checkSong: "${improvEntryController.text}"');
      MarkedString markedString = MarkedString(
        SongBase.entryToUppercase(improvEntryController.text),
      );
      _improvPhrase = Phrase.parse(markedString, 0, _beatsPerBar, null);
      logger.log(
        _logTextEntry,
        'phrase: $_improvPhrase, markedString: "$markedString"',
      );
      isValidSong = markedString.isEmpty;

      if (isValidSong) {
        app.clearMessage();
        improvEntryController.text = _improvPhrase.toString();
        _lastEntry = _improvPhrase.toString();
      } else {
        app.errorMessage('not understood: "$markedString"');
      }
    } catch (e) {
      isValidSong = false;
      app.errorMessage(e.toString());
    }
    logger.log(_logTextEntry, 'app.error: ${app.error}');
    return isValidSong;
  }

  bool isValidSong = false;

  double chordFontSize = 14;

  TextEditingController progEntryController = TextEditingController(text: '');
  FocusNode progEntryFocusNode = FocusNode();

  TextEditingController improvEntryController = TextEditingController(
    text: _lastEntry,
  );
  FocusNode improvEntryFocusNode = FocusNode();

  List<DropdownMenuItem<musical_key.MajorKey>> _keyDropDownMenuList = [];

  final FocusManager focusManager = FocusManager.instance;
  final FocusNode focusNode = FocusNode();
}

class ImprovPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (_chordCols.isEmpty) {
      return;
    }
    final brush = Paint()
      ..style = PaintingStyle.fill
      ..strokeWidth = 3;
    const double radius = _measureWidth / 3;

    const double xOff = 50;
    const double pentatonicOff = xOff;
    const double scaleOff = xOff + _measureWidth / 2;
    // const double chordXOff = scaleOff + _measureWidth / 2;
    const double yOff = 30;
    bool repeatRequired =
        _chordCols.isNotEmpty &&
        _chordCols.first?.scaleChord != _chordCols.last?.scaleChord;

    // title row
    for (int c = 0; c < _chordCols.length; c++) {
      Chord? chord = _chordCols[c];
      if (chord == null) {
        continue;
      }

      final Offset offset = Offset(
        xOff + _measureWidth + 2 * radius + c * _measureWidth,
        _defaultChordFontSize,
      );
      _textPaint(
        canvas,
        size,
        chord.toString(),
        offset,
        textStyle: const TextStyle(
          color: Colors.black,
          fontSize: 2.5 * _defaultChordFontSize,
          fontWeight: FontWeight.bold,
        ),
        centered: true,
      );
    }
    {
      final Offset offset = Offset(scaleOff, _defaultChordFontSize);
      _textPaint(canvas, size, '+scale', offset, centered: true);
    }
    {
      final Offset offset = Offset(pentatonicOff, _defaultChordFontSize);
      _textPaint(canvas, size, 'penta\ntonic', offset, centered: true);
    }
    if (repeatRequired) {
      final Offset offset = Offset(
        xOff + 2 * radius + (_chordCols.length + 1) * _measureWidth,
        _defaultChordFontSize,
      );
      _textPaint(canvas, size, 'repeat', offset, centered: true);
    }

    logger.log(_logNotes, 'key: $_selectedKey, mode: $_selectedMode');

    //  left side pentatonic scale
    {
      for (final ChordComponent component
          in (_selectedMode.isMajor
                  ? PentatonicScale.major
                  : PentatonicScale.minor)
              .degrees) {
        final ScaleNote scaleNote = _selectedKey
            .getKeyScaleNoteByHalfStep(component.halfSteps)
            .asFlat();
        Offset offset = Offset(
          pentatonicOff,
          yOff +
              (MusicConstants.halfStepsPerOctave + 1 - component.halfSteps) *
                  _rowHeight,
        );
        brush.color =
            _scaleNoteColors[scaleNote.halfStep %
                MusicConstants.halfStepsPerOctave];
        canvas.drawCircle(offset, 0.5 * radius, brush);
        _textPaint(
          canvas,
          size,
          '${component.scaleNumber} $scaleNote',
          offset,
          centered: true,
        );
      }
    }

    //  left side scale additions
    //  don't include pentatonics
    {
      PentatonicScale pentatonicScale = _selectedMode.isMajor
          ? PentatonicScale.major
          : PentatonicScale.minor;
      for (final ChordComponent component in _selectedMode.chordComponents) {
        if (pentatonicScale.degrees.contains(component)) continue;

        final ScaleNote scaleNote = _selectedKey.getKeyScaleNoteByHalfStep(
          component.halfSteps,
        );
        Offset offset = Offset(
          scaleOff,
          yOff +
              (MusicConstants.halfStepsPerOctave + 1 - component.halfSteps) *
                  _rowHeight,
        );
        brush.color =
            _scaleNoteColors[scaleNote.halfStep %
                MusicConstants.halfStepsPerOctave];
        canvas.drawCircle(offset, 0.5 * radius, brush);
        _textPaint(
          canvas,
          size,
          '${component.scaleNumber} $scaleNote',
          offset,
          centered: true,
        );
      }
    }

    //  measure background containers
    {
      Paint paint = Paint()..color = Colors.black12;
      int m = 0;
      for (Measure measure in _improvPhrase.measures) {
        final left = xOff + _measureWidth * (m + 1);
        final top = yOff + radius / 2;
        RRect rRect = RRect.fromLTRBXY(
          left,
          top,
          left + _measureWidth * measure.chords.length + radius / 2,
          top + _rowHeight * (MusicConstants.halfStepsPerOctave + 2),
          radius,
          radius,
        );
        canvas.drawRRect(rRect, paint);
        m += measure.chords.length;
        m++;
      }
    }

    //  draw the relationships in the background
    for (int r = 0; r < MusicConstants.halfStepsPerOctave; r++) {
      for (int c = 0; c < _chordCols.length; c++) {
        ScaleNote? scaleNote = _scaleNoteGrid.get(r, c);
        if (scaleNote != null) {
          final Offset offset = Offset(
            xOff + _measureWidth + radius + c * _measureWidth + radius,
            yOff +
                (MusicConstants.halfStepsPerOctave - r) * _rowHeight +
                radius,
          );
          brush.color =
              _scaleNoteColors[scaleNote.halfStep %
                  MusicConstants.halfStepsPerOctave];

          //  find the next use of the scale note
          {
            int nextC;
            for (nextC = c + 1; nextC < _chordCols.length; nextC++) {
              if (_scaleNoteGrid.get(r, nextC) != null) {
                break;
              }
            }

            final nextX =
                radius + nextC * _measureWidth + radius; //  loop to the first
            if (nextC == _chordCols.length) {
              if (_chordCols.first?.scaleChord == _chordCols.last?.scaleChord) {
                break;
              }
              nextC = 0;
            }

            for (
              int nextR = 0;
              nextR < MusicConstants.halfStepsPerOctave;
              nextR++
            ) {
              ScaleNote? nextScaleNote = _scaleNoteGrid.get(nextR, nextC);
              if (scaleNote == nextScaleNote) {
                canvas.drawLine(
                  offset,
                  Offset(
                    xOff + _measureWidth + nextX,
                    yOff +
                        (MusicConstants.halfStepsPerOctave - nextR) *
                            _rowHeight +
                        radius,
                  ),
                  brush,
                );
              }
            }
          }
        }
      }
    }

    //  draw the scale notes
    for (int r = 0; r < MusicConstants.halfStepsPerOctave; r++) {
      for (int c = 0; c < _chordCols.length; c++) {
        ScaleNote? scaleNote = _scaleNoteGrid.get(r, c);
        if (scaleNote != null) {
          final Offset offset = Offset(
            xOff +
                _measureWidth +
                radius +
                c * _measureWidth +
                _measureWidth / 4,
            yOff +
                (MusicConstants.halfStepsPerOctave - r) * _rowHeight +
                radius,
          );
          brush.color =
              _scaleNoteColors[scaleNote.halfStep %
                  MusicConstants.halfStepsPerOctave];
          canvas.drawCircle(offset, radius, brush);

          _textPaint(
            canvas,
            size,
            scaleNote.toString(),
            offset,
            textStyle: const TextStyle(
              color: Colors.black,
              fontSize: 3 * _defaultChordFontSize,
              fontWeight: FontWeight.bold,
            ),
            centered: true,
          );
        }
      }
    }

    //  repeat the first scale notes without the scale note labels
    if (repeatRequired) {
      for (int r = 0; r < MusicConstants.halfStepsPerOctave; r++) {
        int c = 0;
        ScaleNote? scaleNote = _scaleNoteGrid.get(r, c);
        if (scaleNote != null) {
          final Offset offset = Offset(
            xOff +
                _measureWidth +
                radius +
                _chordCols.length * _measureWidth +
                radius,
            yOff +
                (MusicConstants.halfStepsPerOctave - r) * _rowHeight +
                radius,
          );
          brush.color =
              _scaleNoteColors[scaleNote.halfStep %
                  MusicConstants.halfStepsPerOctave];
          canvas.drawCircle(offset, 0.5 * radius, brush);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false; // Return true if your configuration properties change dynamically
  }

  void _textPaint(
    Canvas canvas,
    Size size,
    String text,
    Offset offset, {
    TextStyle textStyle = const TextStyle(
      color: Colors.black,
      fontSize: _defaultChordFontSize,
      fontWeight: FontWeight.bold,
    ),
    bool centered = false,
  }) {
    final textSpan = TextSpan(text: text, style: textStyle);

    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr, // Text direction is required
      // maxLines: 2,
    );

    textPainter.layout(
      minWidth: 0,
      maxWidth: size.width, // Prevents text from overflowing the canvas width
    );

    textPainter.paint(
      canvas,
      offset -
          (centered
              ? Offset(textPainter.width / 2, textPainter.height / 2)
              : Offset.zero),
    );
  }
}

class DiatonicOrMeasure {
  DiatonicOrMeasure({this.diatonic, this.measure}) {
    assert((isDiatonic && isMeasure) == false); //  only one!
  }

  static List<DiatonicOrMeasure> parse(
    musical_key.MajorKey key,
    Mode mode,
    String s,
  ) {
    const beats = 4;
    List<DiatonicOrMeasure> ret = [];

    for (String diatonicLabel in s.split(' ')) {
      if (diatonicLabel.isEmpty) continue;

      Diatonic? diatonic;
      final String lowCaseLabel = diatonicLabel.toLowerCase();
      for (Diatonic d in (mode.isMajor ? majorDiatonics : minorDiatonics)) {
        if (lowCaseLabel == d.label.toLowerCase()) {
          diatonic = d;
          break;
        }
      }
      if (diatonic == null) {
        try {
          Measure measure = Measure.parseString(diatonicLabel, beats);
          ret.add(DiatonicOrMeasure(measure: measure));
        } catch (e) {
          app.errorMessage('not understood: "$diatonicLabel"');
          throw ('Value not found for: "$diatonicLabel", error: $e');
        }
      } else {
        ret.add(DiatonicOrMeasure(diatonic: diatonic));
      }
    }
    app.clearMessage();

    return ret;
  }

  @override
  String toString() {
    return '${diatonic != null ? '${diatonic?.label}' : ''}'
        '${measure != null ? '${measure?.toMarkup()}' : ''}';
  }

  bool get isDiatonic => diatonic != null;

  bool get isMeasure => measure != null;

  Diatonic? diatonic;
  Measure? measure;
}
