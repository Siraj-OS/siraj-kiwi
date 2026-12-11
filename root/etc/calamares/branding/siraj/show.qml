import QtQuick 2.15
import calamares.slideshow 1.0

Presentation {
    id: presentation

    property int currentIndex: 0
    readonly property var slideCaptions: [
        qsTr("جاري تثبيت النسخة الأولى من نظام سراج ١.٠ (نور) — تجربة عربية متكاملة على نواة CachyOS"),
        qsTr("واجهة زمرّد (Zumurrud) مع خط IBM Plex Sans Arabic وأيقونات Papirus الخضراء"),
        qsTr("تطبيقات يومية جاهزة: مواقيت الصلاة والقرآن الكريم، متصفح Waterfox، وحزمة LibreOffice"),
        qsTr("أدوات تطوير متكاملة مع VSCodium وطرفية Kwi ودعم Wine و Bottles وتحديثات Discover")
    ]

    Timer {
        interval: 7000
        running: true
        repeat: true
        onTriggered: {
            presentation.currentIndex = (presentation.currentIndex + 1) % 4
            presentation.goToNextSlide()
        }
    }

    Component {
        id: slideView
        Item {
            property string imgSource: ""

            Rectangle {
                anchors.fill: parent
                color: "#0F1722"

                Image {
                    id: coverImg
                    anchors.top: parent.top
                    anchors.topMargin: 16
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: footerBar.top
                    anchors.margins: 16
                    source: imgSource
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }

                Rectangle {
                    id: footerBar
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 24
                    anchors.rightMargin: 24
                    anchors.bottomMargin: 14
                    height: 44
                    radius: 12
                    color: "#152334"
                    border.color: "#243A54"
                    border.width: 1

                    Row {
                        id: dotsRow
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Repeater {
                            model: 4
                            Rectangle {
                                width: index === presentation.currentIndex ? 22 : 8
                                height: 8
                                radius: 4
                                color: index === presentation.currentIndex ? "#59CD90" : "#3B526B"
                                Behavior on width { NumberAnimation { duration: 220 } }
                            }
                        }
                    }

                    Text {
                        anchors.left: dotsRow.right
                        anchors.right: parent.right
                        anchors.leftMargin: 14
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignRight
                        fontSizeMode: Text.Fit
                        minimumPixelSize: 10
                        text: presentation.slideCaptions[presentation.currentIndex]
                        color: "#E2E8F0"
                        font.family: "IBM Plex Sans Arabic"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                }
            }
        }
    }

    Slide {
        Loader {
            anchors.fill: parent
            sourceComponent: slideView
            onLoaded: item.imgSource = "slide1.png"
        }
    }

    Slide {
        Loader {
            anchors.fill: parent
            sourceComponent: slideView
            onLoaded: item.imgSource = "slide2.png"
        }
    }

    Slide {
        Loader {
            anchors.fill: parent
            sourceComponent: slideView
            onLoaded: item.imgSource = "slide3.png"
        }
    }

    Slide {
        Loader {
            anchors.fill: parent
            sourceComponent: slideView
            onLoaded: item.imgSource = "slide4.png"
        }
    }
}
