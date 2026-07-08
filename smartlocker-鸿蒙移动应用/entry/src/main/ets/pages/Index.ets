/**
 * App Entry Page - Scan Page
 * The first page shown when the app launches
 */
import { ScanPage } from './ScanPage';

@Entry
@Component
struct Index {
  build() {
    Column() {
      ScanPage()
    }
    .width('100%')
    .height('100%')
  }
}
