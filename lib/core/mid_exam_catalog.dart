/// Returns the bundled mid exam PDFs for a department and subject.
abstract final class MidExamCatalog {
  static const Map<String, Map<String, List<String>>> _assets = {
    'Freshman': {
      'Communicative English Language Skills': [
        'AMU 2013.pdf', 'AMU 2014.pdf', 'AMU 2016.pdf', 'AMU 2017.pdf',
        'AMU 2018.pdf', 'DDU.pdf', 'GdU.pdf', 'JU 2018.pdf',
      ],
      'General Psychology': [
        'AASTU 2017.pdf', 'AAU 2019.pdf', 'AMU 2013.pdf', 'AMU 2014.pdf',
        'AMU 2015.pdf', 'AMU 2016.pdf', 'AMU 2017.pdf', 'AMU 2018.pdf',
        'Arsi U.pdf', 'BDU 2017.pdf', 'DTU 2013.pdf', 'DU 2013.pdf',
        'JU 2017.pdf', 'MWU 2017.pdf', 'WSU 2014.pdf',
      ],
      'Geography': [
        'Ambo 2017.pdf', 'AMU 2013.pdf', 'AMU 2014.pdf', 'AMU 2015.pdf',
        'AMU 2016.pdf', 'AMU 2017.pdf', 'AMU 2018.pdf', 'ArsiU 2014.pdf',
        'AssosaU 2016.pdf', 'BDU 2015.pdf', 'Gdu 2014.pdf', 'GdU 2017.pdf',
        'HmU 2014.pdf', 'Mettu 2014.pdf', 'MWU 2017.pdf', 'WcU 2014.pdf',
        'Wollo 2014.pdf', 'Wollo 2016.pdf',
      ],
      'Logic and Critical Thinking': [
        'AMU 2013.pdf', 'AMU 2015.pdf', 'AMU 2016.pdf', 'AMU 2017.pdf',
        'AMU 2018.pdf', 'BDU 2017.pdf', 'BDU 2018.pdf', 'HU 2017.pdf',
        'Injibara 2017.pdf', 'JkU 2017.pdf', 'JU 2016.pdf', 'WCU 2017.pdf',
      ],
      'Mathematics for Natural Science': [
        'AASTU 2014.pdf', 'AAU collection.pdf', 'AMU 2013.pdf', 'AMU 2014.pdf',
        'AMU 2016.pdf', 'AMU 2017.pdf', 'AMU 2018.pdf', 'DDU.pdf',
        'DMU 2014.pdf', 'DU .pdf', 'HmU collection.pdf', 'HU collection.pdf',
        'JU collection.pdf', 'JU.pdf', 'WcU 2015.pdf', 'WkU 2014.pdf',
      ],
      'Physics': [
        'AAU collection.pdf', 'AMU 2012.pdf', 'AMU 2013.pdf', 'AMU 2015.pdf',
        'AMU 2016.pdf', 'AMU 2017.pdf', 'AMU 2018.pdf', 'DU.pdf',
        'Gdu collection.pdf', 'HmU collection.pdf', 'HWU collection.pdf',
        'JU collection.pdf', 'WKU.pdf', 'WSU collection.pdf',
      ],
      'Physical Fitness': ['AMU 2017.pdf', 'HU 2011.pdf', 'JU 2012.pdf'],
    },
    'Pre-Engineering': {
      'Anthropology': [
        'AMU 2014-2017.pdf', 'AMU.pdf', 'Arsi.pdf', 'BDU (1).pdf', 'BdU.pdf',
        'DMU.pdf', 'GdU.pdf', 'HmU 2016.pdf', 'HU 2017.pdf', 'JJU.pdf',
        'JU 2013.pdf', 'MkU.pdf', 'Selale.pdf', 'WoSU.pdf',
      ],
      'Applied Mathematics I': [
        'AASTU 2011.pdf', 'AASTU 2017.pdf', 'AAU 2004.pdf', 'AMU2015.pdf',
        'AMU2016.pdf', 'AMU2017.pdf', 'Applied .pdf',
      ],
      'C++ Programming': [
        'AASTU .pdf', 'AASTU.pdf', 'AAU 2016.pdf', 'AAU.pdf',
        'AMU 2017.pdf', 'AMU 214-2016.pdf', 'c++ .pdf', 'c++.pdf', 'HU.pdf',
        'JU 2015.pdf',
      ],
      'Communicative English II': ['AMU 2016.pdf', 'HU.pdf'],
      'Entrepreneurship': [
        'AASTU 2017.pdf', 'AASTU.pdf', 'AMU 2014-2017.pdf', 'HmU (1).pdf',
        'Hmu.pdf', 'HU.pdf', 'JU.pdf',
      ],
      'History of Ethiopia': [
        'AMU 2015.pdf', 'AMU 2016-2017.pdf', 'AMU 2017.pdf', 'BDU 2017.pdf',
        'DDU 2015.pdf', 'DMU.pdf', 'HmU.pdf', 'HU (1).pdf', 'HU.pdf',
        'JU 2015.pdf', 'WoU.pdf',
      ],
      'Introduction to Emerging Technologies': [
        'AAU 2011.pdf', 'AMU 2014-2017.pdf', 'DDU.pdf', 'HmU.pdf',
        'HU 2017.pdf', 'JU 2014.pdf',
      ],
      'Moral and Civics': [
        'AASTU 2013.pdf', 'AMU 2014-2017.pdf', 'Arsi 2016.pdf', 'BDU 2018.pdf',
        'BdU.pdf', 'DDU 2017.pdf', 'Gdu 2014.pdf', 'HU 2015.pdf',
        'HU 2017.pdf', 'JU 2014.pdf', 'JU 2016.pdf', 'WoU.pdf',
      ],
    },
    'Others': {
      'Anthropology': [
        'AMU 2014-2017.pdf', 'AMU.pdf', 'Arsi.pdf', 'BDU (1).pdf', 'BdU.pdf',
        'DMU.pdf', 'GdU.pdf', 'HmU 2016.pdf', 'HU 2017.pdf', 'JJU.pdf',
        'JU 2013.pdf', 'MkU.pdf', 'Selale.pdf', 'WoSU.pdf',
      ],
      'Communicative English II': ['AMU 2016.pdf', 'HU.pdf'],
      'Entrepreneurship': [
        'AASTU 2017.pdf', 'AASTU.pdf', 'AMU 2014-2017.pdf', 'HmU (1).pdf',
        'Hmu.pdf', 'HU.pdf', 'JU.pdf',
      ],
      'General Biology': [
        'AMU collection.pdf', 'Arsi 2014.pdf', 'BDU.pdf', 'HU 2015.pdf',
        'HU 2017.pdf',
      ],
      'General Chemistry': [
        'AMU 2014-2017.pdf', 'ASTU.pdf', 'BDU.pdf', 'HU.pdf', 'SlU.pdf',
        'WdU.pdf',
      ],
      'History of Ethiopia': [
        'AMU 2015.pdf', 'AMU 2016-2017.pdf', 'AMU 2017.pdf', 'BDU 2017.pdf',
        'DDU 2015.pdf', 'DMU.pdf', 'HmU.pdf', 'HU (1).pdf', 'HU.pdf',
        'JU 2015.pdf', 'WoU.pdf',
      ],
      'Introduction to Emerging Technologies': [
        'AAU 2011.pdf', 'AMU 2014-2017.pdf', 'DDU.pdf', 'HmU.pdf',
        'HU 2017.pdf', 'JU 2014.pdf',
      ],
      'Moral and Civics': [
        'AASTU 2013.pdf', 'AMU 2014-2017.pdf', 'Arsi 2016.pdf', 'BDU 2018.pdf',
        'BdU.pdf', 'DDU 2017.pdf', 'Gdu 2014.pdf', 'HU 2015.pdf',
        'HU 2017.pdf', 'JU 2014.pdf', 'JU 2016.pdf', 'WoU.pdf',
      ],
    },
  };

  static List<String> filesFor(String department, String subject) =>
      _assets[department]?[subject] ?? const [];

  static String assetPath(String department, String subject, String file) =>
      'assets/mid/$department/$subject/$file';

  static String titleFor(String file) =>
      file.toLowerCase().endsWith('.pdf') ? file.substring(0, file.length - 4) : file;

}
