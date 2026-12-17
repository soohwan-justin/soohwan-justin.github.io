# Skip the Git history lookup until the first commit.
if system('git', 'rev-parse', '--verify', '--quiet', 'HEAD', out: File::NULL, err: File::NULL)
    Jekyll::Hooks.register :posts, :post_init do |post|
        dates = IO.popen(['git', 'log', '-2', '--format=%aI', '--', post.path], &:readlines)
        post.data['last_modified_at'] = dates.first.strip if dates.size > 1
    end
end
