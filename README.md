# Fedipub

Fedipub is an engine that brings ActivityPub to Ruby on Rails application.

> [!note]
> This project was know as _Federails_ (and the `federails` gem and extensions) and has been
> renamed recently to Fedipub.

## Community

You can join the [matrix chat room](https://matrix.to/#/#fedipub:matrix.org) to chat with humans.

Open issues or feature requests on the [issue tracker](https://gitlab.com/fedipub/fedipub/-/issues)

## Features

This engine is meant to be used in Rails applications to add the ability to act as an ActivityPub server.

As the project is in an early stage of development we're unable to provide a clean list of what works and what is missing.

The general direction is to be able to:

- publish and subscribe to any type of content
- have a discovery endpoint (`webfinger`)
- have a following/followers system
- implement all the parts of the (RFC) labelled with **MUST** and **MUST NOT**
- implement some or all the parts of the RFC labelled with **SHOULD** and **SHOULD NOT**
- maybe implement the parts of the RFC labelled with **MAY**

## Supported Ruby on Rails versions

This gem is tested against non end-of-life versions of [Ruby](https://endoflife.date/ruby) and [Rails](https://endoflife.date/rails):

- Ruby versions 3.3, 3.4 and 4.0
- Rails 7.2 to 8.1.

Feel free to open an issue if we missed something

It _may_ work on other versions, but we won't provide support.

## Documentation

- [Usage](docs/usage.md)
- [Common questions](docs/faq.md)
- [Contributing](CONTRIBUTING.md)

Follow request handling examples, including the current `after_followed` / `follow.accept!(follow_activity: ...)` callback
shape, are documented in [Usage](docs/usage.md).

## Extensions

Extensions add extra features to Fedipub:

- [Fedipub Frontend](https://gitlab.com/fedipub/fedipub-frontend/)
  > Quickstart controllers and views for Rails apps using Fedipub
- [Fedipub Moderation](https://gitlab.com/fedipub/fedipub-moderation/)
  > A gem that provides trust & safety for Fedipub

## Projects using Fedipub

- [Manyfold](https://github.com/manyfold3d/manyfold)
- [Prismo](https://github.com/mbajur/prismo)

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Contributing

See [CONTRIBUTING](CONTRIBUTING.md) to have an overview of the process and the tools we use.

### Contributors

- [echarp](https://gitlab.com/echarp)
- [Francesco Urdih](https://gitlab.com/francesco.urdih)
- [James Smith](https://gitlab.com/floppy.uk)
- [Manuel Tancoigne](https://gitlab.com/mtancoigne)
- [pessi-v](https://github.com/pessi-v)

### Indirect contributions

- Gitlab runners are graciously provided by [Coopaname](https://coopaname.coop), a French cooperative.
- This project was funded through the [NGI0 Commons Fund](https://nlnet.nl/commonsfund), a fund established by [NLnet](https://nlnet.nl/) with financial support from the European Commission's [Next Generation Internet](https://ngi.eu/) program. Learn more at the NLnet [project page](https://nlnet.nl/project/Fedipub/).
