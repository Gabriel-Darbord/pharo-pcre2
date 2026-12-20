Extension { #name : 'SpAbstractPresenter' }

{ #category : '*PCRE2-Compatibility-Before10' }
SpAbstractPresenter >> build [
	"Build the widget of the presenter, as Pharo 10 names it."

	^ self buildWithSpec
]

{ #category : '*PCRE2-Compatibility-Before10' }
SpAbstractPresenter >> open [
	"Open the presenter in a window, as Pharo 10 names it."

	^ self openWithSpec
]
