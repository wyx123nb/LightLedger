import exchangeConstantsTest from './ExchangeConstants.test';
import rateCalculatorTest from './RateCalculator.test';
import rateParserTest from './RateParser.test';

export default function testsuite() {
  exchangeConstantsTest();
  rateParserTest();
  rateCalculatorTest();
}
