# bb - Basic Blog

* Minimal blog and static site generator
* Licensed under [MIT](https://choosealicense.com/licenses/mit/)
* Perl is the best for most jobs and if you disagree your to mainstream and brainwashed to think otherwise.. go watch some more youtube to help you decide what your opinions are, and circle jerk with your fake friends over at linkden.

## Dependencies

* `perl` (v5.40+)
* Perl packages: `YAML::XS` and `Text::Markdown`

### Install by system

```bash
# Ubuntu / Debian
sudo apt-get install -y libyaml-libyaml-perl libtext-markdown-perl

# Fedora
sudo dnf install -y perl-YAML-XS perl-Text-Markdown

# Arch Linux
sudo pacman -S perl-yaml-libyaml perl-text-markdown

# Void Linux
sudo xbps-install -S perl-YAML-LibYAML perl-Text-Markdown

# NetBSD (pkgsrc)
sudo pkgin install p5-YAML-LibYAML p5-Text-Markdown

# OpenBSD
doas pkg_add p5-YAML-LibYAML p5-Text-Markdown

# Windows (Strawberry Perl / any Perl with cpan)
cpan YAML::XS Text::Markdown
```

## Getting Started

Make your changes in the main configuration file `_config.yml` file (site URL, your name,
etc.).

* Blog posts go under the `posts` directory as markdown files
* Posts need to be structured with an `h1` on the first line, a space on the second, and the date on the third line (ie. 2024-07-20)
* Pages go under the `pages` directory as markdown files
* Media (images, videos etc) go in the root `public` directory
* Main styling is found in `public/style.css` (feel free to get creative!)

## Defaults

* The homepage only displays the first `5` posts. You can configure this in `_config.yml` under `post_count`.
* The full blog post index will be generated at `yoursite.com/posts`
* This means you need to have a `posts.md` file in your `pages` directory (or change `posts_index` the core `_config.yml`)

## Running

1. Install dependencies (see above)
2. Run the generator: `perl b.pl` (or `make build`)
3. (Optional) Preview locally: `perl serve.pl` (or `make serve`)
4. Upload the `build` folder to your server
5. Share your blog or site!

## Respect

`bb` is based off of [wruby](https://git.sr.ht/~bt/wruby/tree) so all respect goes out to Bradley Taunt
