import { describe, expect, it } from '@ohos/hypium';
import { ReceiptConstants } from '../main/ets/constants/ReceiptConstants';
import { ReceiptNameUtil } from '../main/ets/viewmodel/ReceiptNameUtil';

export default function receiptNameUtilTest() {
  describe('ReceiptNameUtilTest', () => {
    it('extOf_mediaUriWithUpperCaseJpgGivesLowerCase', 0, () => {
      // 相册返回的图片地址：扩展名是大写的
      expect(ReceiptNameUtil.extOf('file://media/Photo/12/IMG_20261204_093015/IMG_0012.JPG')).assertEqual('jpg');
    });

    it('extOf_plainFileNames', 0, () => {
      expect(ReceiptNameUtil.extOf('a.png')).assertEqual('png');
      expect(ReceiptNameUtil.extOf('IMG_1.HEIC')).assertEqual('heic');
    });

    it('extOf_recognizesEverySupportedExtension', 0, () => {
      expect(ReceiptNameUtil.extOf('photo.png')).assertEqual('png');
      expect(ReceiptNameUtil.extOf('photo.jpg')).assertEqual('jpg');
      expect(ReceiptNameUtil.extOf('photo.jpeg')).assertEqual('jpeg');
      expect(ReceiptNameUtil.extOf('photo.webp')).assertEqual('webp');
      expect(ReceiptNameUtil.extOf('photo.heic')).assertEqual('heic');
    });

    it('extOf_ignoresLetterCase', 0, () => {
      expect(ReceiptNameUtil.extOf('Photo.Png')).assertEqual('png');
      expect(ReceiptNameUtil.extOf('PHOTO.JPEG')).assertEqual('jpeg');
      expect(ReceiptNameUtil.extOf('photo.WebP')).assertEqual('webp');
    });

    it('extOf_noExtensionGivesDefault', 0, () => {
      expect(ReceiptNameUtil.extOf('photo')).assertEqual('jpg');
      expect(ReceiptNameUtil.extOf('')).assertEqual('jpg');
      // 以点结尾：点后面什么都没有
      expect(ReceiptNameUtil.extOf('photo.')).assertEqual('jpg');
      // 点只出现在目录名里，文件名本身没有扩展名
      expect(ReceiptNameUtil.extOf('file://media/Photo/3/IMG.2026/photo')).assertEqual('jpg');
    });

    it('extOf_unknownExtensionGivesDefault', 0, () => {
      expect(ReceiptNameUtil.extOf('anim.gif')).assertEqual('jpg');
      expect(ReceiptNameUtil.extOf('note.txt')).assertEqual('jpg');
      expect(ReceiptNameUtil.extOf('scan.bmp')).assertEqual('jpg');
    });

    it('extOf_onlyLooksAfterLastDot', 0, () => {
      expect(ReceiptNameUtil.extOf('a.b.c.webp')).assertEqual('webp');
      expect(ReceiptNameUtil.extOf('photo.png.txt')).assertEqual('jpg');
      expect(ReceiptNameUtil.extOf('.png')).assertEqual('png');
    });

    it('extOf_queryLikeTailGivesDefault', 0, () => {
      // 最后一个点之后带着别的字符，就不是已知的扩展名，一律按默认扩展名处理
      expect(ReceiptNameUtil.extOf('photo.jpg?x=1')).assertEqual('jpg');
      expect(ReceiptNameUtil.extOf('photo.png?x=1')).assertEqual('jpg');
    });

    it('extOf_defaultIsTheDefaultExtConstant', 0, () => {
      expect(ReceiptNameUtil.extOf('photo')).assertEqual(ReceiptConstants.DEFAULT_EXT);
    });

    it('extOf_sampleReceiptIsPng', 0, () => {
      // 示例票据复制到票据目录后仍然是 png 文件
      expect(ReceiptNameUtil.extOf(ReceiptConstants.SAMPLE_RAWFILE)).assertEqual('png');
    });

    it('buildName_joinsPrefixTimestampAndExtension', 0, () => {
      expect(ReceiptNameUtil.buildName(1700000000000, 'png')).assertEqual('receipt_1700000000000.png');
      expect(ReceiptNameUtil.buildName(1796347715520, 'jpg')).assertEqual('receipt_1796347715520.jpg');
      expect(ReceiptNameUtil.buildName(0, 'heic')).assertEqual('receipt_0.heic');
    });

    it('buildName_differentTimestampsGiveDifferentNames', 0, () => {
      const first: string = ReceiptNameUtil.buildName(1796347715520, 'png');
      const second: string = ReceiptNameUtil.buildName(1796347715521, 'png');
      expect(first === second).assertFalse();
    });

    it('buildName_keepsExtensionReadableByExtOf', 0, () => {
      // 之后要按文件名取回扩展名（如保存到相册时），两者必须对得上
      expect(ReceiptNameUtil.extOf(ReceiptNameUtil.buildName(1796347715520, 'png'))).assertEqual('png');
      expect(ReceiptNameUtil.extOf(ReceiptNameUtil.buildName(1796347715520, 'jpeg'))).assertEqual('jpeg');
      expect(ReceiptNameUtil.extOf(ReceiptNameUtil.buildName(1796347715520, 'heic'))).assertEqual('heic');
    });
  });
}
